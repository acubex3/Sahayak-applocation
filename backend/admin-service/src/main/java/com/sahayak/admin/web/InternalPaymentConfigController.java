package com.sahayak.admin.web;

import com.sahayak.admin.domain.AppRuntimeConfig;
import com.sahayak.admin.domain.AppRuntimeConfigRepository;
import com.sahayak.admin.service.AppConfigSecretCipher;
import com.sahayak.common.api.ApiResponse;
import com.sahayak.common.error.ApiException;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestHeader;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;

@RestController
@RequestMapping("/internal/v1/app-config/payment")
public class InternalPaymentConfigController {
    private static final String TOKEN_HEADER = "X-Internal-Token";

    public record PaymentSettings(boolean enabled, String mode, String gateway, String keyId,
                                  String keySecret, boolean testMode) {
    }

    private final AppRuntimeConfigRepository repository;
    private final AppConfigSecretCipher secretCipher;
    private final String internalToken;

    public InternalPaymentConfigController(AppRuntimeConfigRepository repository,
                                           AppConfigSecretCipher secretCipher,
                                           @Value("${sahayak.internal.token:}") String internalToken) {
        this.repository = repository;
        this.secretCipher = secretCipher;
        this.internalToken = internalToken;
    }

    @GetMapping
    public ApiResponse<PaymentSettings> get(@RequestHeader(value = TOKEN_HEADER, required = false) String token) {
        if (internalToken == null || internalToken.isBlank() || token == null
                || !MessageDigest.isEqual(internalToken.getBytes(StandardCharsets.UTF_8),
                token.getBytes(StandardCharsets.UTF_8))) {
            throw new ApiException(HttpStatus.UNAUTHORIZED, "Invalid internal token");
        }
        AppRuntimeConfig config = repository.findById("default").orElseGet(AppRuntimeConfig::defaults);
        String secret = null;
        if (config.isPaymentEnabled() && "ONLINE".equalsIgnoreCase(config.getPaymentMode())
                && "RAZORPAY".equalsIgnoreCase(config.getPaymentGateway())
                && config.getKeySecret() != null && !config.getKeySecret().isBlank()) {
            secret = secretCipher.decrypt(config.getKeySecret());
        }
        return ApiResponse.ok(new PaymentSettings(config.isPaymentEnabled(), config.getPaymentMode(),
                config.getPaymentGateway(), config.getKeyId(), secret, config.isPaymentTestMode()));
    }
}
