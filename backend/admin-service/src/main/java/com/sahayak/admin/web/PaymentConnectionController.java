package com.sahayak.admin.web;

import com.sahayak.admin.domain.AdminWorkspace;
import com.sahayak.admin.domain.AppRuntimeConfig;
import com.sahayak.admin.domain.AppRuntimeConfigRepository;
import com.sahayak.admin.security.AdminJwtService.AdminPrincipal;
import com.sahayak.admin.service.AdminAccess;
import com.sahayak.admin.service.AppConfigSecretCipher;
import com.sahayak.admin.service.RazorpayKeyId;
import com.sahayak.admin.service.RazorpaySecrets;
import com.sahayak.common.api.ApiResponse;
import com.sahayak.common.error.ApiException;
import org.springframework.http.HttpStatus;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.client.RestClient;
import org.springframework.web.client.RestClientResponseException;
import org.springframework.web.client.ResourceAccessException;

@RestController
public class PaymentConnectionController {
    private final AppRuntimeConfigRepository repository;
    private final AdminAccess access;
    private final AppConfigSecretCipher secretCipher;
    private final RazorpaySecrets razorpaySecrets;
    private final RestClient razorpay = RestClient.builder()
            .baseUrl("https://api.razorpay.com/v1")
            .build();

    public PaymentConnectionController(AppRuntimeConfigRepository repository, AdminAccess access,
                                       AppConfigSecretCipher secretCipher, RazorpaySecrets razorpaySecrets) {
        this.repository = repository;
        this.access = access;
        this.secretCipher = secretCipher;
        this.razorpaySecrets = razorpaySecrets;
    }

    @PostMapping("/api/v1/admin/app-config/payment/test-connection")
    public ApiResponse<String> testConnection(@AuthenticationPrincipal AdminPrincipal admin) {
        access.require(admin, AdminWorkspace.SUPER_ADMIN);
        AppRuntimeConfig config = repository.findById("default").orElseGet(AppRuntimeConfig::defaults);
        String keyId = RazorpayKeyId.VALUE;
        String keySecret = razorpaySecrets.keySecret(config.getKeySecret(), secretCipher);
        if (keySecret == null || keySecret.isBlank()) {
            throw ApiException.badRequest(
                    "Configure RAZORPAY_KEY_SECRET on the backend before testing");
        }

        String expectedPrefix = config.isPaymentTestMode() ? "rzp_test_" : "rzp_live_";
        if (!keyId.startsWith(expectedPrefix)) {
            throw ApiException.badRequest(config.isPaymentTestMode()
                    ? "Test Mode requires a Razorpay test Key ID"
                    : "Live Mode requires a Razorpay live Key ID");
        }

        try {
            razorpay.get()
                    .uri(uriBuilder -> uriBuilder.path("/payments").queryParam("count", 1).build())
                    .headers(headers -> headers.setBasicAuth(keyId, keySecret))
                    .retrieve()
                    .toBodilessEntity();
            return ApiResponse.ok("Razorpay connection successful");
        } catch (RestClientResponseException ex) {
            if (ex.getStatusCode().value() == 401 || ex.getStatusCode().value() == 403) {
                throw ApiException.badRequest("Razorpay rejected the saved credentials or key mode");
            }
            throw new ApiException(HttpStatus.BAD_GATEWAY, "Razorpay connection test failed");
        } catch (ResourceAccessException ex) {
            throw new ApiException(HttpStatus.BAD_GATEWAY, "Could not reach Razorpay over HTTPS");
        }
    }
}
