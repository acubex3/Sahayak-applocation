package com.sahayak.booking.client;

import com.sahayak.common.error.ApiException;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Component;
import org.springframework.web.client.ResourceAccessException;
import org.springframework.web.client.RestClient;
import org.springframework.web.client.RestClientResponseException;

@Component
public class PaymentConfigClient {
    private static final String CONFIG_PATH = "/internal/v1/app-config/payment";
    private final RestClient rest;
    private final String internalToken;

    public PaymentConfigClient(@Value("${sahayak.admin.base-url}") String baseUrl,
                               @Value("${sahayak.internal.token:}") String internalToken) {
        this.rest = RestClient.builder().baseUrl(baseUrl).build();
        this.internalToken = internalToken;
    }

    public PaymentSettings get() {
        if (internalToken == null || internalToken.isBlank()) {
            throw new ApiException(HttpStatus.SERVICE_UNAVAILABLE, "Payment configuration is unavailable");
        }
        try {
            Envelope response = rest.get().uri(CONFIG_PATH)
                    .header("X-Internal-Token", internalToken)
                    .retrieve().body(Envelope.class);
            if (response == null || !response.success() || response.data() == null) {
                throw new ApiException(HttpStatus.SERVICE_UNAVAILABLE, "Payment configuration is unavailable");
            }
            return response.data();
        } catch (RestClientResponseException | ResourceAccessException ex) {
            throw new ApiException(HttpStatus.SERVICE_UNAVAILABLE, "Payment configuration is unavailable");
        }
    }

    public record PaymentSettings(boolean enabled, String mode, String gateway, String keyId,
                                  String keySecret, boolean testMode, String webhookSecret,
                                  Integer bookingPlatformChargePublished) {
        public PaymentSettings(boolean enabled, String mode, String gateway, String keyId,
                               String keySecret, boolean testMode) {
            this(enabled, mode, gateway, keyId, keySecret, testMode, null, null);
        }
        public PaymentSettings(boolean enabled, String mode, String gateway, String keyId,
                               String keySecret, boolean testMode, String webhookSecret) {
            this(enabled, mode, gateway, keyId, keySecret, testMode, webhookSecret, null);
        }
    }

    private record Envelope(boolean success, PaymentSettings data, String message) {
    }
}
