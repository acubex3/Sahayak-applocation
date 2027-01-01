package com.sahayak.admin.service;

import org.junit.jupiter.api.Test;

import java.util.Base64;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNull;

class RazorpaySecretsTest {
    private final AppConfigSecretCipher cipher =
            new AppConfigSecretCipher(Base64.getEncoder().encodeToString(new byte[32]));

    @Test
    void environmentKeySecretOverridesEncryptedAdminSecret() {
        RazorpaySecrets secrets = new RazorpaySecrets("aws-key-secret", "aws-webhook-secret");

        assertEquals("aws-key-secret", secrets.keySecret(cipher.encrypt("stored-key-secret"), cipher));
        assertEquals("aws-webhook-secret", secrets.webhookSecret(cipher.encrypt("stored-webhook-secret"), cipher));
    }

    @Test
    void encryptedAdminKeySecretIsUsedWhenEnvironmentSecretIsMissing() {
        RazorpaySecrets secrets = new RazorpaySecrets("", "");

        assertEquals("stored-key-secret", secrets.keySecret(cipher.encrypt("stored-key-secret"), cipher));
        assertEquals("stored-webhook-secret", secrets.webhookSecret(cipher.encrypt("stored-webhook-secret"), cipher));
    }

    @Test
    void missingSecretsResolveToNull() {
        RazorpaySecrets secrets = new RazorpaySecrets("", "");

        assertNull(secrets.keySecret(null, cipher));
        assertNull(secrets.webhookSecret(null, cipher));
    }
}
