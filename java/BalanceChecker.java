package sms.java;

import java.io.IOException;
import java.math.BigDecimal;

public class BalanceChecker {
    public BigDecimal balance() throws IOException {
        return JawalyApi.request("me/packages", null).getBigDecimal("total_balance");
    }

    public void checkBalance() {
        try {
            System.out.println("Your balance: " + balance());
        } catch (IOException | RuntimeException e) {
            System.err.println("Error checking balance: " + e.getMessage());
        }
    }
}
