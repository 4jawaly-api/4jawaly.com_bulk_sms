package com.jawaly.sms;

import android.util.Base64;
import org.json.JSONArray;
import org.json.JSONObject;
import java.io.BufferedReader;
import java.io.IOException;
import java.io.InputStream;
import java.io.InputStreamReader;
import java.io.OutputStream;
import java.net.HttpURLConnection;
import java.net.URL;
import java.nio.charset.StandardCharsets;
import java.util.ArrayList;
import java.util.List;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;
import java.util.concurrent.Future;

public class JawalySMSService implements AutoCloseable {
    private static final String BASE = "https://api-sms.4jawaly.com/api/v1/account/area/";
    private final String authorization;
    private final ExecutorService workers = Executors.newFixedThreadPool(5);

    public JawalySMSService(String appId, String appSecret) {
        if (blank(appId) || blank(appSecret)) throw new IllegalArgumentException("Missing credentials");
        byte[] credentials = (appId + ":" + appSecret).getBytes(StandardCharsets.UTF_8);
        authorization = "Basic " + Base64.encodeToString(credentials, Base64.NO_WRAP);
    }

    private static boolean blank(String value) {
        return value == null || value.trim().isEmpty();
    }

    public static class Result<T> {
        private final T data;
        private final String error;

        private Result(T data, String error) {
            this.data = data;
            this.error = error;
        }

        public static <T> Result<T> success(T data) { return new Result<>(data, null); }
        public static <T> Result<T> error(String error) {
            return new Result<>(null, blank(error) ? "Request failed" : error);
        }

        public boolean isSuccess() { return error == null; }
        public T getData() { return data; }
        public String getError() { return error; }
    }

    private interface Decoder<T> {
        T decode(JSONObject data) throws Exception;
    }

    private <T> Future<Result<T>> request(String path, JSONObject body, Decoder<T> decoder) {
        return workers.submit(() -> {
            HttpURLConnection connection = null;
            try {
                connection = (HttpURLConnection) new URL(BASE + path).openConnection();
                connection.setConnectTimeout(10000);
                connection.setReadTimeout(30000);
                connection.setInstanceFollowRedirects(false);
                connection.setRequestProperty("Authorization", authorization);
                connection.setRequestProperty("Accept", "application/json");
                if (body != null) {
                    connection.setRequestMethod("POST");
                    connection.setRequestProperty("Content-Type", "application/json");
                    connection.setDoOutput(true);
                    byte[] bytes = body.toString().getBytes(StandardCharsets.UTF_8);
                    connection.setFixedLengthStreamingMode(bytes.length);
                    try (OutputStream out = connection.getOutputStream()) { out.write(bytes); }
                }
                int status = connection.getResponseCode();
                if (status < 200 || status >= 300) return Result.error("HTTP " + status);
                StringBuilder text = new StringBuilder();
                try (InputStream input = connection.getInputStream();
                     BufferedReader reader = new BufferedReader(new InputStreamReader(input, StandardCharsets.UTF_8))) {
                    String line;
                    while ((line = reader.readLine()) != null) text.append(line);
                }
                JSONObject json = new JSONObject(text.toString());
                if (json.optInt("code", 200) != 200) return Result.error(json.optString("message", "API error"));
                return Result.success(decoder.decode(json));
            } catch (Exception e) {
                return Result.error(e.getMessage());
            } finally {
                if (connection != null) connection.disconnect();
            }
        });
    }

    public Future<Result<String>> sendSMS(String message, List<String> numbers, String sender) {
        if (blank(message) || blank(sender) || numbers == null || numbers.isEmpty())
            throw new IllegalArgumentException("Message, sender and recipients are required");
        for (String number : numbers)
            if (blank(number)) throw new IllegalArgumentException("Empty recipient");
        try {
            JSONObject sms = new JSONObject().put("text", message)
                    .put("sender", sender).put("numbers", new JSONArray(numbers));
            JSONObject body = new JSONObject().put("messages", new JSONArray().put(sms));
            return request("sms/send", body, json -> {
                JSONArray messages = json.optJSONArray("messages");
                JSONObject first = messages == null ? null : messages.optJSONObject(0);
                if (first != null && !first.isNull("err_text") && !blank(first.optString("err_text")))
                    throw new IOException(first.getString("err_text"));
                if (json.isNull("job_id") || blank(json.optString("job_id")))
                    throw new IOException("Missing job_id");
                return json.getString("job_id");
            });
        } catch (org.json.JSONException e) {
            throw new IllegalArgumentException("Invalid message", e);
        }
    }

    public Future<Result<Double>> checkBalance() {
        return request("me/packages", null, json -> json.getDouble("total_balance"));
    }

    public Future<Result<List<String>>> getSenders() {
        return request("senders", null, json -> {
            JSONArray items = json.getJSONArray("items");
            List<String> names = new ArrayList<>();
            for (int i = 0; i < items.length(); i++) names.add(items.getJSONObject(i).getString("sender_name"));
            return names;
        });
    }

    public void shutdown() { workers.shutdown(); }
    @Override public void close() { shutdown(); }
}
