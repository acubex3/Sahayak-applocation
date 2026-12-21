package com.sahayak.admin.web;

import com.sahayak.admin.domain.AppRuntimeConfig;
import com.sahayak.admin.domain.AppRuntimeConfigRepository;
import com.sahayak.admin.repository.AdminActivityRepository;
import com.sahayak.admin.security.AdminJwtService.AdminPrincipal;
import com.sahayak.admin.service.AdminAccess;
import com.sahayak.admin.service.AppConfigSecretCipher;
import com.sahayak.admin.service.RazorpayKeyId;
import com.sahayak.admin.service.RazorpaySecrets;
import com.sahayak.admin.web.dto.AppConfigDtos;
import org.junit.jupiter.api.Test;

import java.util.Base64;
import java.util.Optional;
import java.util.UUID;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

class AppConfigControllerTest {
    @Test
    void savesOnlineConfigWithoutAdminKeyIdWhenBackendKeySecretIsConfigured() {
        AppRuntimeConfigRepository configs = mock(AppRuntimeConfigRepository.class);
        AdminAccess access = mock(AdminAccess.class);
        AdminActivityRepository activities = mock(AdminActivityRepository.class);
        AppConfigSecretCipher cipher =
                new AppConfigSecretCipher(Base64.getEncoder().encodeToString(new byte[32]));
        AppRuntimeConfig current = AppRuntimeConfig.defaults();
        when(configs.findById("default")).thenReturn(Optional.of(current));
        when(configs.save(any(AppRuntimeConfig.class))).thenAnswer(invocation -> invocation.getArgument(0));

        AppConfigController controller = new AppConfigController(configs, access, cipher,
                new RazorpaySecrets("server-side-key-secret", ""), activities);
        var admin = new AdminPrincipal(UUID.randomUUID(), "admin@example.com");
        var payment = new AppConfigDtos.PaymentConfigRequest(
                true, "ONLINE", "RAZORPAY", null, null, null, false);
        var ads = new AppConfigDtos.AdConfig(
                false, "NONE", null, null, null, null, null,
                false, false, false, false, false, 5, 1, true);

        var result = controller.updateConfig(admin, new AppConfigDtos.ConfigRequest(payment, ads, null, null));

        assertEquals(RazorpayKeyId.VALUE, result.data().payment().keyId());
        verify(configs).save(current);
    }
}
