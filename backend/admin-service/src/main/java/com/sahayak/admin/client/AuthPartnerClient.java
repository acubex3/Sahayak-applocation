package com.sahayak.admin.client;

import com.fasterxml.jackson.databind.ObjectMapper;
import com.sahayak.common.error.ApiException;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.core.ParameterizedTypeReference;
import org.springframework.http.HttpStatus;
import org.springframework.http.HttpStatusCode;
import org.springframework.stereotype.Component;
import org.springframework.web.client.ResourceAccessException;
import org.springframework.web.client.RestClient;
import org.springframework.web.client.RestClientResponseException;

import java.time.Instant;
import java.util.List;
import java.util.Map;
import java.util.HashMap;
import java.util.UUID;
import java.util.function.Supplier;

/**
 * Calls auth-service's /internal/v1/partners API. Errors from auth are mapped so that
 * a bad internal token never looks like an admin session expiry to the browser.
 */
@Component
public class AuthPartnerClient {

    private static final String TOKEN_HEADER = "X-Internal-Token";
    private static final ParameterizedTypeReference<Envelope<List<PartnerDto>>> LIST_TYPE =
            new ParameterizedTypeReference<>() {
            };
    private static final ParameterizedTypeReference<Envelope<PartnerDto>> ITEM_TYPE =
            new ParameterizedTypeReference<>() {
            };

    public record PartnerDto(
            UUID id,
            String name,
            String email,
            String mobile,
            String shopName,
            String address,
            Double latitude,
            Double longitude,
            String idProofUrl,
            String categoryId,
            String approvalStatus,
            String rejectionReason,
            Instant createdAt,
            Instant reviewedAt,
            boolean hasPhoto) {
    }

    public record Photo(byte[] bytes, String contentType) {
    }

    public record Document(byte[] bytes, String contentType) {
    }

    public Document idProof(UUID partnerId) {
        try {
            var response = rest.get()
                    .uri("/internal/v1/partners/{id}/id-proof", partnerId)
                    .header(TOKEN_HEADER, internalToken)
                    .retrieve()
                    .toEntity(byte[].class);
            var type = response.getHeaders().getContentType();
            return new Document(response.getBody(),
                    type == null ? "application/octet-stream" : type.toString());
        } catch (RestClientResponseException e) {
            throw mapError(e);
        } catch (ResourceAccessException e) {
            throw new ApiException(HttpStatus.SERVICE_UNAVAILABLE, "Partner service is unavailable");
        }
    }

    public Photo photo(UUID partnerId) {
        try {
            var response = rest.get()
                    .uri("/internal/v1/partners/{id}/photo", partnerId)
                    .header(TOKEN_HEADER, internalToken)
                    .retrieve()
                    .toEntity(byte[].class);
            var type = response.getHeaders().getContentType();
            return new Photo(response.getBody(), type == null ? "image/jpeg" : type.toString());
        } catch (RestClientResponseException e) {
            throw new ApiException(HttpStatus.NOT_FOUND, "Photo not found");
        } catch (ResourceAccessException e) {
            throw new ApiException(HttpStatus.SERVICE_UNAVAILABLE, "Partner service is unavailable");
        }
    }

    private record Envelope<T>(boolean success, T data, String message) {
    }

    private final RestClient rest;
    private final String internalToken;
    private final ObjectMapper mapper;

    public AuthPartnerClient(@Value("${sahayak.auth.base-url}") String baseUrl,
                             @Value("${sahayak.internal.token}") String internalToken,
                             ObjectMapper mapper) {
        this.rest = RestClient.builder().baseUrl(baseUrl).build();
        this.internalToken = internalToken;
        this.mapper = mapper;
    }

    public List<PartnerDto> list(String status) {
        return call(() -> rest.get()
                .uri(uri -> uri.path("/internal/v1/partners").queryParam("status", status).build())
                .header(TOKEN_HEADER, internalToken)
                .retrieve()
                .body(LIST_TYPE));
    }

    public PartnerDto approve(UUID partnerId) {
        return call(() -> rest.post()
                .uri("/internal/v1/partners/{id}/approve", partnerId)
                .header(TOKEN_HEADER, internalToken)
                .retrieve()
                .body(ITEM_TYPE));
    }

    public PartnerDto reject(UUID partnerId, String reason) {
        return call(() -> rest.post()
                .uri("/internal/v1/partners/{id}/reject", partnerId)
                .header(TOKEN_HEADER, internalToken)
                .body(new RejectBody(reason))
                .retrieve()
                .body(ITEM_TYPE));
    }

    public PartnerDto updateCredentials(UUID partnerId, String mobile, String password) {
        return call(() -> rest.put()
                .uri("/internal/v1/partners/{id}/credentials", partnerId)
                .header(TOKEN_HEADER, internalToken)
                .body(new CredentialsBody(mobile, password))
                .retrieve()
                .body(ITEM_TYPE));
    }

    public PartnerDto createFromAdmin(String name, String mobile, String email, String password,
                                      String categoryId, String shopName, String address) {
        Map<String, Object> body = new HashMap<>();
        body.put("name", name);
        body.put("mobile", mobile);
        body.put("email", email);
        body.put("password", password);
        body.put("categoryId", categoryId);
        body.put("shopName", shopName);
        body.put("address", address);
        return call(() -> rest.post().uri("/internal/v1/partners/admin-create")
                .header(TOKEN_HEADER, internalToken).body(body).retrieve().body(ITEM_TYPE));
    }

    public PartnerDto updateProfile(UUID partnerId, String name, String email, String shopName, String address) {
        Map<String, Object> body = new HashMap<>();
        body.put("name", name);
        body.put("email", email);
        body.put("shopName", shopName);
        body.put("address", address);
        return call(() -> rest.put().uri("/internal/v1/partners/{id}/profile", partnerId)
                .header(TOKEN_HEADER, internalToken).body(body).retrieve().body(ITEM_TYPE));
    }

    public void erase(UUID partnerId) {
        try {
            rest.delete()
                    .uri("/internal/v1/partners/{id}", partnerId)
                    .header(TOKEN_HEADER, internalToken)
                    .retrieve()
                    .toBodilessEntity();
        } catch (RestClientResponseException e) {
            throw mapError(e);
        } catch (ResourceAccessException e) {
            throw new ApiException(HttpStatus.SERVICE_UNAVAILABLE, "Partner service is unavailable");
        }
    }

    private record RejectBody(String reason) {
    }

    private record CredentialsBody(String mobile, String password) {
    }

    private <T> T call(Supplier<Envelope<T>> request) {
        try {
            Envelope<T> envelope = request.get();
            if (envelope == null || envelope.data() == null) {
                throw new ApiException(HttpStatus.BAD_GATEWAY, "Unexpected response from partner service");
            }
            return envelope.data();
        } catch (RestClientResponseException e) {
            throw mapError(e);
        } catch (ResourceAccessException e) {
            throw new ApiException(HttpStatus.SERVICE_UNAVAILABLE, "Partner service is unavailable");
        }
    }

    private ApiException mapError(RestClientResponseException e) {
        HttpStatusCode code = e.getStatusCode();
        if (code.value() == HttpStatus.NOT_FOUND.value()) {
            return new ApiException(HttpStatus.NOT_FOUND, "Partner not found");
        }
        if (code.value() == HttpStatus.BAD_REQUEST.value()) {
            return new ApiException(HttpStatus.BAD_REQUEST, messageOf(e, "Invalid request"));
        }
        if (code.value() == HttpStatus.CONFLICT.value()) {
            return new ApiException(HttpStatus.CONFLICT,
                    messageOf(e, "Account change conflicts with existing data"));
        }
        return new ApiException(HttpStatus.BAD_GATEWAY, "Partner service error");
    }

    private String messageOf(RestClientResponseException e, String fallback) {
        try {
            String message = mapper.readTree(e.getResponseBodyAsString()).path("message").asText("");
            return message.isBlank() ? fallback : message;
        } catch (Exception ignored) {
            return fallback;
        }
    }
}
