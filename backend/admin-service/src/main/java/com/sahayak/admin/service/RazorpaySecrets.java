package com.sahayak.admin.service;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Component;

@Component
public class RazorpaySecrets {
    private final String keySecret;
    private final String webhookSecret;

    public RazorpaySecrets(@Value("${RAZORPAY_KEY_SECRET:}") String keySecret,
                           @Value("${RAZORPAY_WEBHOOK_SECRET:}") String webhookSecret) {
        this.keySecret = keySecret;
        this.webhookSecret = webhookSecret;
    }

    public String keySecret(String storedValue, AppConfigSecretCipher cipher) {
        if (cipher.isEncrypted(storedValue)) {
            return cipher.decrypt(storedValue);
        }
        return resolve(keySecret, storedValue, cipher);
    }

    public String webhookSecret(String storedValue, AppConfigSecretCipher cipher) {
        return resolve(webhookSecret, storedValue, cipher);
    }

    public boolean hasKeySecret(String storedValue) {
        return hasText(keySecret) || hasText(storedValue);
    }

    public boolean hasWebhookSecret(String storedValue) {
        return hasText(webhookSecret) || hasText(storedValue);
    }

    private static String resolve(String environmentValue, String storedValue, AppConfigSecretCipher cipher) {
        if (hasText(environmentValue)) {
            return environmentValue.trim();
        }
        return hasText(storedValue) ? cipher.decrypt(storedValue) : null;
    }

    private static boolean hasText(String value) {
        return value != null && !value.isBlank();
    }
}
