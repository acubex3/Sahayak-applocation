package com.sahayak.admin.service;

import org.junit.jupiter.api.Test;

import java.util.Base64;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNotEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;

class AppConfigSecretCipherTest {

    private final AppConfigSecretCipher cipher =
            new AppConfigSecretCipher(Base64.getEncoder().encodeToString(new byte[32]));

    @Test
    void encryptsAndDecryptsPaymentSecretsWithoutPersistingPlaintext() {
        String first = cipher.encrypt("provider-secret");
        String second = cipher.encrypt("provider-secret");

        assertNotEquals("provider-secret", first);
        assertNotEquals(first, second);
        assertEquals("provider-secret", cipher.decrypt(first));
    }

    @Test
    void rejectsTamperedCiphertext() {
        String encrypted = cipher.encrypt("provider-secret");
        String tampered = encrypted.substring(0, encrypted.length() - 2) + "AA";

        assertThrows(IllegalStateException.class, () -> cipher.decrypt(tampered));
    }

    @Test
    void refusesToEncryptWithoutAnApplicationKey() {
        AppConfigSecretCipher unconfigured = new AppConfigSecretCipher("");

        assertThrows(IllegalStateException.class, () -> unconfigured.encrypt("provider-secret"));
    }
}
