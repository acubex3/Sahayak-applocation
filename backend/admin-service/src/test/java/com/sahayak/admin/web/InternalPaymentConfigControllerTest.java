package com.sahayak.admin.web;

import com.sahayak.admin.domain.AppRuntimeConfig;
import com.sahayak.admin.domain.AppRuntimeConfigRepository;
import com.sahayak.admin.service.AppConfigSecretCipher;
import com.sahayak.admin.service.RazorpayKeyId;
import com.sahayak.admin.service.RazorpaySecrets;
import org.junit.jupiter.api.Test;

import java.util.Base64;
import java.util.Optional;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.when;

class InternalPaymentConfigControllerTest {
    @Test
    void returnsCodeConfiguredKeyIdForBookingService() {
        AppRuntimeConfigRepository configs = mock(AppRuntimeConfigRepository.class);
        when(configs.findById("default")).thenReturn(Optional.of(AppRuntimeConfig.defaults()));
        AppConfigSecretCipher cipher =
                new AppConfigSecretCipher(Base64.getEncoder().encodeToString(new byte[32]));
        InternalPaymentConfigController controller = new InternalPaymentConfigController(
                configs, cipher, new RazorpaySecrets("backend-key-secret", ""), "internal-token");

        var result = controller.get("internal-token");

        assertEquals(RazorpayKeyId.VALUE, result.data().keyId());
        assertEquals("backend-key-secret", result.data().keySecret());
    }
}
