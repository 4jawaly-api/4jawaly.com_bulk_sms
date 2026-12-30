package sms.java;

import java.io.IOException;
import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.nio.charset.StandardCharsets;
import java.time.Duration;
import org.json.JSONObject;

final class JawalyApi {
    private static final HttpClient CLIENT = HttpClient.newBuilder()
        .connectTimeout(Duration.ofSeconds(10)).build();

    private JawalyApi() {}

    static JSONObject request(String path, JSONObject body) throws IOException {
        HttpRequest.Builder builder = HttpRequest.newBuilder()
            .uri(URI.create(Config.getBaseUrl() + "account/area/" + path))
            .timeout(Duration.ofSeconds(30))
            .header("Authorization", Config.getAuthHeader())
            .header("Accept", "application/json");
        if (body != null) {
            builder.header("Content-Type", "application/json")
                .POST(HttpRequest.BodyPublishers.ofString(body.toString(), StandardCharsets.UTF_8));
        }
        HttpResponse<String> response;
        try {
            response = CLIENT.send(builder.build(), HttpResponse.BodyHandlers.ofString(StandardCharsets.UTF_8));
        } catch (InterruptedException e) {
            Thread.currentThread().interrupt();
            throw new IOException("Request interrupted", e);
        }
        int status = response.statusCode();
        if (status < 200 || status >= 300) throw new IOException("HTTP " + status);
        JSONObject result = new JSONObject(response.body());
        if (result.optInt("code", 200) != 200)
            throw new IOException(result.optString("message", "API error"));
        return result;
    }
}
