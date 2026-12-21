package com.sahayak.admin.client;

import com.fasterxml.jackson.databind.ObjectMapper;
import com.sahayak.common.api.ApiResponse;
import com.sahayak.common.error.ApiException;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.core.ParameterizedTypeReference;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Component;
import org.springframework.web.client.ResourceAccessException;
import org.springframework.web.client.RestClient;
import org.springframework.web.client.RestClientResponseException;

import java.time.Instant;
import java.util.List;
import java.util.UUID;
import java.util.function.Supplier;

@Component
public class AuthCustomerClient {

    private static final String TOKEN_HEADER = "X-Internal-Token";
    private static final ParameterizedTypeReference<ApiResponse<List<CustomerAccount>>> LIST_TYPE =
            new ParameterizedTypeReference<>() {
            };
    private static final ParameterizedTypeReference<ApiResponse<CustomerAccount>> ITEM_TYPE =
            new ParameterizedTypeReference<>() {
            };

    public record CustomerAccount(UUID id, String name, String mobile, String email,
                                  boolean mobileVerified, String address, Instant createdAt, Instant updatedAt) {
    }

    private final RestClient rest;
    private final String internalToken;
    private final ObjectMapper mapper;

    public AuthCustomerClient(@Value("${sahayak.auth.base-url}") String baseUrl,
                              @Value("${sahayak.internal.token}") String internalToken,
                              ObjectMapper mapper) {
        this.rest = RestClient.builder().baseUrl(baseUrl).build();
        this.internalToken = internalToken;
        this.mapper = mapper;
    }

    public List<CustomerAccount> list() {
        return call(() -> rest.get().uri("/internal/v1/users/customers")
                .header(TOKEN_HEADER, internalToken).retrieve().body(LIST_TYPE));
    }

    public CustomerAccount get(UUID id) {
        return call(() -> rest.get().uri("/internal/v1/users/customers/{id}", id)
                .header(TOKEN_HEADER, internalToken).retrieve().body(ITEM_TYPE));
    }

    public void updateCredentials(UUID id, String mobile, String password) {
        execute(() -> rest.put().uri("/internal/v1/users/customers/{id}/credentials", id)
                .header(TOKEN_HEADER, internalToken)
                .body(new CredentialsBody(mobile, password))
                .retrieve().toBodilessEntity());
    }

    public void erase(UUID id) {
        execute(() -> rest.delete().uri("/internal/v1/users/customers/{id}", id)
                .header(TOKEN_HEADER, internalToken)
                .retrieve().toBodilessEntity());
    }

    private record CredentialsBody(String mobile, String password) {
    }

    private void execute(Supplier<?> request) {
        try {
            request.get();
        } catch (RestClientResponseException error) {
            throw mapError(error);
        } catch (ResourceAccessException error) {
            throw new ApiException(HttpStatus.SERVICE_UNAVAILABLE, "Auth service is unavailable");
        }
    }

    private <T> T call(Supplier<ApiResponse<T>> request) {
        try {
            ApiResponse<T> response = request.get();
            if (response == null || response.data() == null) {
                throw new ApiException(HttpStatus.BAD_GATEWAY, "Unexpected response from auth service");
            }
            return response.data();
        } catch (RestClientResponseException error) {
            throw mapError(error);
        } catch (ResourceAccessException error) {
            throw new ApiException(HttpStatus.SERVICE_UNAVAILABLE, "Auth service is unavailable");
        }
    }

    private ApiException mapError(RestClientResponseException error) {
        HttpStatus status = HttpStatus.resolve(error.getStatusCode().value());
        if (status == HttpStatus.BAD_REQUEST || status == HttpStatus.CONFLICT || status == HttpStatus.NOT_FOUND) {
            String message = "Auth service rejected the account change";
            try {
                String upstreamMessage = mapper.readTree(error.getResponseBodyAsString())
                        .path("message").asText("");
                if (!upstreamMessage.isBlank()) message = upstreamMessage;
            } catch (Exception ignored) {
                // Keep the explicit fallback message for malformed upstream error bodies.
            }
            return new ApiException(status, message);
        }
        return new ApiException(HttpStatus.BAD_GATEWAY, "Auth service error");
    }
}
