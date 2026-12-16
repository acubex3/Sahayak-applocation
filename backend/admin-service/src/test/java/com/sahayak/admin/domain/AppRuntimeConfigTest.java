package com.sahayak.admin.domain;

import com.sahayak.admin.service.AppConfigSecretCipher;
import com.sahayak.admin.web.dto.AppConfigDtos.AdConfig;
import com.sahayak.admin.web.dto.AppConfigDtos.ConfigRequest;
import com.sahayak.admin.web.dto.AppConfigDtos.PaymentConfigRequest;
import org.junit.jupiter.api.Test;

import java.util.Base64;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertTrue;

class AppRuntimeConfigTest {

    private final AppConfigSecretCipher cipher =
            new AppConfigSecretCipher(Base64.getEncoder().encodeToString(new byte[32]));

    @Test
    void defaultsToPayAfterServiceForBackwardCompatibility() {
        AppRuntimeConfig config = AppRuntimeConfig.defaults();

        assertTrue(config.isPaymentEnabled());
        assertEquals("PAY_AFTER_SERVICE", config.getPaymentMode());
    }

    @Test
    void encryptsSecretsAndPreservesThemWhenAdminLeavesFieldsBlank() {
        AppRuntimeConfig config = AppRuntimeConfig.defaults();
        config.update(request("provider-secret", "webhook-secret"), cipher);
        String encryptedKey = config.getKeySecret();
        String encryptedWebhook = config.getWebhookSecret();

        assertTrue(cipher.isEncrypted(encryptedKey));
        assertTrue(cipher.isEncrypted(encryptedWebhook));
        config.update(request("", ""), cipher);

        assertEquals(encryptedKey, config.getKeySecret());
        assertEquals(encryptedWebhook, config.getWebhookSecret());
        assertEquals("provider-secret", cipher.decrypt(config.getKeySecret()));
        assertEquals("webhook-secret", cipher.decrypt(config.getWebhookSecret()));
    }

    private static ConfigRequest request(String keySecret, String webhookSecret) {
        return new ConfigRequest(
                new PaymentConfigRequest(true, "ONLINE", "RAZORPAY", "key-id",
                        keySecret, webhookSecret, true),
                new AdConfig(false, "NONE", null, null, null, null, null,
                        false, false, false, false, false, 5, 1, true),
                null);
    }
}
