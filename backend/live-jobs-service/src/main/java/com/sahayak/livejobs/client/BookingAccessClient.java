package com.sahayak.livejobs.client;

import com.sahayak.common.error.ApiException;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.core.ParameterizedTypeReference;
import org.springframework.http.HttpStatus;
import org.springframework.http.HttpStatusCode;
import org.springframework.http.ResponseEntity;
import org.springframework.stereotype.Component;
import org.springframework.web.client.RestClient;
import org.springframework.web.client.RestClientException;

import java.util.UUID;

@Component
public class BookingAccessClient {

    private final RestClient client;
    private final String internalToken;

    public BookingAccessClient(
            RestClient bookingRestClient,
            @Value("${sahayak.internal.token:}") String internalToken) {
        this.client = bookingRestClient;
        this.internalToken = internalToken;
    }

    public boolean hasActiveAccess(UUID partnerId) {
        if (internalToken.isBlank()) {
            throw new ApiException(HttpStatus.SERVICE_UNAVAILABLE,
                    "Live Work subscription verification is not configured");
        }
        ResponseEntity<Envelope<Boolean>> response;
        try {
            response = client.get()
                    .uri("/internal/v1/partner-access/{partnerId}/active", partnerId)
                    .header("X-Internal-Token", internalToken)
                    .retrieve()
                    .onStatus(HttpStatusCode::isError, (request, result) -> {
                    })
                    .toEntity(new ParameterizedTypeReference<>() {
                    });
        } catch (RestClientException ex) {
            throw new ApiException(HttpStatus.SERVICE_UNAVAILABLE,
                    "Subscription service is unavailable");
        }
        if (!response.getStatusCode().is2xxSuccessful()
                || response.getBody() == null
                || response.getBody().data() == null) {
            throw new ApiException(HttpStatus.SERVICE_UNAVAILABLE,
                    "Subscription service returned an invalid response");
        }
        return response.getBody().data();
    }

    public boolean consumeLiveWorkAccess(UUID userId, String product) {
        if (internalToken.isBlank()) {
            throw new ApiException(HttpStatus.SERVICE_UNAVAILABLE,
                    "Live Work subscription verification is not configured");
        }
        ResponseEntity<Envelope<Boolean>> response;
        try {
            response = client.post()
                    .uri("/internal/v1/partner-access/live-work/{userId}/{product}/consume", userId, product)
                    .header("X-Internal-Token", internalToken)
                    .retrieve()
                    .onStatus(HttpStatusCode::isError, (request, result) -> {
                    })
                    .toEntity(new ParameterizedTypeReference<>() {
                    });
        } catch (RestClientException ex) {
            throw new ApiException(HttpStatus.SERVICE_UNAVAILABLE,
                    "Subscription service is unavailable");
        }
        Envelope<Boolean> body = response.getBody();
        if (response.getStatusCode().value() == HttpStatus.FORBIDDEN.value()) {
            throw new ApiException(HttpStatus.FORBIDDEN,
                    body == null || body.message() == null
                            ? "A Live Work subscription is required" : body.message());
        }
        if (!response.getStatusCode().is2xxSuccessful()
                || body == null || !body.success() || body.data() == null) {
            throw new ApiException(HttpStatus.SERVICE_UNAVAILABLE,
                    "Subscription service returned an invalid response");
        }
        return body.data();
    }

    private record Envelope<T>(boolean success, T data, String message) {
    }
}
