package sms.java;

import java.io.IOException;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.List;
import java.util.concurrent.CompletableFuture;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;
import org.json.JSONArray;
import org.json.JSONObject;

/** Send in bounded parallel batches. A returned job ID confirms acceptance. */
public class SMSSender implements AutoCloseable {
    private static final int WORKERS = 5;
    private final ExecutorService executor = Executors.newFixedThreadPool(WORKERS);

    private static boolean blank(String value) { return value == null || value.isBlank(); }

    private static JSONObject sendChunk(String message, String[] numbers, String sender) {
        JSONObject sms = new JSONObject().put("text", message).put("sender", sender)
            .put("numbers", new JSONArray(numbers));
        JSONObject payload = new JSONObject().put("messages", new JSONArray().put(sms));
        JSONObject result = new JSONObject().put("numbers", new JSONArray(numbers));
        try {
            JSONObject reply = JawalyApi.request("sms/send", payload);
            JSONArray messages = reply.optJSONArray("messages");
            JSONObject first = messages == null ? null : messages.optJSONObject(0);
            if (first != null && !blank(first.optString("err_text")))
                return result.put("error", first.getString("err_text"));
            String job = reply.optString("job_id");
            if (blank(job)) return result.put("error", "Missing job_id");
            return result.put("job_id", job);
        } catch (IOException | RuntimeException e) {
            return result.put("error", blank(e.getMessage()) ? "Request failed" : e.getMessage());
        }
    }

    public JSONObject sendSMS(String message, String[] numbers, String sender) {
        if (blank(message) || blank(sender) || numbers == null || numbers.length == 0 ||
            Arrays.stream(numbers).anyMatch(SMSSender::blank)) {
            return new JSONObject().put("success", false)
                .put("error", "Message, sender and recipients are required");
        }
        int count = numbers.length;
        int size = count <= 5 ? count : count <= 100 ? (count + WORKERS - 1) / WORKERS : 100;
        int failed = 0;
        JSONArray jobs = new JSONArray();
        JSONObject errors = new JSONObject();
        // Limit outstanding work as well as the number of concurrent connections.
        for (int start = 0; start < count;) {
            List<CompletableFuture<JSONObject>> batch = new ArrayList<>();
            for (int i = 0; i < WORKERS && start < count; i++) {
                int end = start + Math.min(size, count - start);
                String[] chunk = Arrays.copyOfRange(numbers, start, end);
                batch.add(CompletableFuture.supplyAsync(() -> sendChunk(message, chunk, sender), executor));
                start = end;
            }
            for (CompletableFuture<JSONObject> future : batch) {
                JSONObject result = future.join();
                if (result.has("job_id")) {
                    jobs.put(result.getString("job_id"));
                    continue;
                }
                String reason = result.getString("error");
                JSONArray recipients = result.getJSONArray("numbers");
                failed += recipients.length();
                for (int i = 0; i < recipients.length(); i++) errors.append(reason, recipients.getString(i));
            }
        }
        return new JSONObject().put("success", failed == 0).put("total_success", count - failed)
            .put("total_failed", failed).put("job_ids", jobs).put("errors", errors);
    }

    @Override public void close() { executor.shutdown(); }
}
