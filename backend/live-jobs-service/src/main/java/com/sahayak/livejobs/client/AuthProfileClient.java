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
public class AuthProfileClient {

    private static final String INTERNAL_HEADER = "X-Internal-Token";
    private final RestClient client;
    private final String internalToken;

    public AuthProfileClient(RestClient authRestClient,
                             @Value("${sahayak.internal.token:}") String internalToken) {
        this.client = authRestClient;
        this.internalToken = internalToken;
    }

    public LiveJobsProfile getProfile(UUID userId) {
        if (internalToken.isBlank()) {
            throw new ApiException(HttpStatus.SERVICE_UNAVAILABLE, "User profile lookup is not configured");
        }
        ResponseEntity<Envelope<LiveJobsProfile>> response;
        try {
            response = client.get()
                    .uri("/internal/v1/users/{id}/live-jobs-profile", userId)
                    .header(INTERNAL_HEADER, internalToken)
                    .retrieve()
                    .onStatus(HttpStatusCode::isError, (request, result) -> {
                    })
                    .toEntity(new ParameterizedTypeReference<>() {
                    });
        } catch (RestClientException ex) {
            throw new ApiException(HttpStatus.SERVICE_UNAVAILABLE, "Auth service is unavailable");
        }
        if (response.getStatusCode().value() == HttpStatus.NOT_FOUND.value()) {
            throw ApiException.notFound("Account not found");
        }
        if (!response.getStatusCode().is2xxSuccessful() || response.getBody() == null
                || response.getBody().data() == null) {
            throw new ApiException(HttpStatus.SERVICE_UNAVAILABLE, "Auth service could not return the account profile");
        }
        return response.getBody().data();
    }

    public record Envelope<T>(boolean success, T data, String message) {
    }

    public record LiveJobsProfile(UUID id, String role, String name, String mobile, boolean mobileVerified,
                                  boolean profileComplete, Double latitude, Double longitude) {
    }
}
