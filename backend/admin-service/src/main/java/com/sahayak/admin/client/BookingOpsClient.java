package com.sahayak.admin.client;

import com.fasterxml.jackson.databind.JsonNode;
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

import java.util.Map;
import java.util.function.Supplier;

/**
 * Calls booking-service's /internal/v1/admin API. Responses are passed through as JSON so the
 * booking and ticket shapes are owned by booking-service alone.
 */
@Component
public class BookingOpsClient {

    private static final String TOKEN_HEADER = "X-Internal-Token";
    private static final String BASE = "/internal/v1/admin";
    private static final ParameterizedTypeReference<Envelope> ENVELOPE_TYPE =
            new ParameterizedTypeReference<>() {
            };

    private record Envelope(boolean success, JsonNode data, String message) {
    }

    private final RestClient rest;
    private final String internalToken;
    private final ObjectMapper mapper;

    public BookingOpsClient(@Value("${sahayak.booking.base-url}") String baseUrl,
                            @Value("${sahayak.internal.token}") String internalToken,
                            ObjectMapper mapper) {
        this.rest = RestClient.builder().baseUrl(baseUrl).build();
        this.internalToken = internalToken;
        this.mapper = mapper;
    }

    public JsonNode get(String path) {
        return call(() -> rest.get()
                .uri(BASE + path)
                .header(TOKEN_HEADER, internalToken)
                .retrieve()
                .body(ENVELOPE_TYPE));
    }

    public JsonNode post(String path, Map<String, Object> body) {
        return call(() -> rest.post()
                .uri(BASE + path)
                .header(TOKEN_HEADER, internalToken)
                .body(body)
                .retrieve()
                .body(ENVELOPE_TYPE));
    }

    public JsonNode put(String path, Map<String, ?> body) {
        return call(() -> rest.put()
                .uri(BASE + path)
                .header(TOKEN_HEADER, internalToken)
                .body(body)
                .retrieve()
                .body(ENVELOPE_TYPE));
    }

    public void delete(String path) {
        try {
            rest.delete().uri(BASE + path)
                    .header(TOKEN_HEADER, internalToken)
                    .retrieve().toBodilessEntity();
        } catch (RestClientResponseException error) {
            throw mapError(error);
        } catch (ResourceAccessException error) {
            throw new ApiException(HttpStatus.SERVICE_UNAVAILABLE, "Booking service is unavailable");
        }
    }

    private JsonNode call(Supplier<Envelope> request) {
        try {
            Envelope envelope = request.get();
            if (envelope == null || envelope.data() == null) {
                throw new ApiException(HttpStatus.BAD_GATEWAY, "Unexpected response from booking service");
            }
            return envelope.data();
        } catch (RestClientResponseException e) {
            throw mapError(e);
        } catch (ResourceAccessException e) {
            throw new ApiException(HttpStatus.SERVICE_UNAVAILABLE, "Booking service is unavailable");
        }
    }

    private ApiException mapError(RestClientResponseException e) {
        HttpStatusCode code = e.getStatusCode();
        if (code.value() == HttpStatus.NOT_FOUND.value()) {
            return new ApiException(HttpStatus.NOT_FOUND, messageOf(e, "Not found"));
        }
        if (code.value() == HttpStatus.BAD_REQUEST.value() || code.value() == HttpStatus.CONFLICT.value()) {
            return new ApiException(HttpStatus.valueOf(code.value()), messageOf(e, "Invalid request"));
        }
        return new ApiException(HttpStatus.BAD_GATEWAY, "Booking service error");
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
