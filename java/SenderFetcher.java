package sms.java;

import java.io.IOException;
import java.util.ArrayList;
import java.util.List;
import org.json.JSONArray;

public class SenderFetcher {
    public List<String> senders() throws IOException {
        JSONArray items = JawalyApi.request("senders", null).getJSONArray("items");
        List<String> names = new ArrayList<>();
        for (int i = 0; i < items.length(); i++) names.add(items.getJSONObject(i).getString("sender_name"));
        return names;
    }

    public void fetchSenders() {
        try {
            senders().forEach(System.out::println);
        } catch (IOException | RuntimeException e) {
            System.err.println("Error fetching senders: " + e.getMessage());
        }
    }
}
