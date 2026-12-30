package sms.java;

import java.nio.charset.StandardCharsets;
import java.util.Base64;

public final class Config {
    private Config() {}

    public static String getBaseUrl() { return "https://api-sms.4jawaly.com/api/v1/"; }
    public static String getAppId() { return required("JAWALY_APP_ID"); }
    public static String getAppSecret() { return required("JAWALY_APP_SECRET"); }

    private static String required(String name) {
        String value = System.getenv(name);
        if (value == null || value.isBlank()) throw new IllegalStateException("Set " + name);
        return value;
    }

    public static String getAuthHeader() {
        byte[] bytes = (getAppId() + ":" + getAppSecret()).getBytes(StandardCharsets.UTF_8);
        return "Basic " + Base64.getEncoder().encodeToString(bytes);
    }
}
