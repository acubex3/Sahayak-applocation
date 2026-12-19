package com.sahayak.livejobs.client;

import com.fasterxml.jackson.databind.ObjectMapper;
import com.sahayak.common.error.ApiException;
import org.springframework.core.ParameterizedTypeReference;
import org.springframework.http.HttpStatus;
import org.springframework.http.HttpStatusCode;
import org.springframework.http.ResponseEntity;
import org.springframework.stereotype.Component;
import org.springframework.web.client.RestClient;
import org.springframework.web.client.RestClientException;

import java.time.LocalDate;
import java.time.format.DateTimeParseException;
import java.util.Map;

@Component
public class AppRuntimeConfigClient {

    private final RestClient client;
    private final ObjectMapper objectMapper;

    public AppRuntimeConfigClient(RestClient adminRestClient, ObjectMapper objectMapper) {
        this.client = adminRestClient;
        this.objectMapper = objectMapper;
    }

    public LiveJobAccessConfig liveJobAccess() {
        ResponseEntity<Envelope<Map<String, Object>>> response;
        try {
            response = client.get()
                    .uri("/api/v1/app/config")
                    .retrieve()
                    .onStatus(HttpStatusCode::isError, (request, result) -> {
                    })
                    .toEntity(new ParameterizedTypeReference<>() {
                    });
        } catch (RestClientException ex) {
            throw new ApiException(HttpStatus.SERVICE_UNAVAILABLE,
                    "App configuration service is unavailable");
        }
        Envelope<Map<String, Object>> body = response.getBody();
        if (!response.getStatusCode().is2xxSuccessful()
                || body == null
                || !body.success()
                || body.data() == null) {
            throw new ApiException(HttpStatus.SERVICE_UNAVAILABLE,
                    "App configuration service returned an invalid response");
        }
        Object rawLiveJobs = body.data().get("liveJobs");
        if (!(rawLiveJobs instanceof Map<?, ?> liveJobs)) {
            throw new ApiException(HttpStatus.SERVICE_UNAVAILABLE,
                    "Live Work access settings are missing from app configuration");
        }
        try {
            LiveJobAccessConfig config =
                    objectMapper.convertValue(liveJobs, LiveJobAccessConfig.class);
            return config.withParsedDates();
        } catch (IllegalArgumentException | DateTimeParseException ex) {
            throw new ApiException(HttpStatus.SERVICE_UNAVAILABLE,
                    "Live Work access settings are invalid");
        }
    }

    public record LiveJobAccessConfig(
            boolean freeEnabled,
            Integer liveJobPrice,
            boolean subscriptionRequired,
            boolean offerEnabled,
            String offerType,
            Integer offerValue,
            String offerStartDate,
            String offerEndDate) {
        private LiveJobAccessConfig withParsedDates() {
            try {
                if (offerStartDate != null && !offerStartDate.isBlank()) {
                    LocalDate.parse(offerStartDate);
                }
                if (offerEndDate != null && !offerEndDate.isBlank()) {
                    LocalDate end = LocalDate.parse(offerEndDate);
                    LocalDate start = offerStartDate == null || offerStartDate.isBlank()
                            ? null : LocalDate.parse(offerStartDate);
                    if (start != null && end.isBefore(start)) {
                        throw new IllegalArgumentException("Offer end date precedes start date");
                    }
                }
                if (offerValue != null && offerValue < 0) {
                    throw new IllegalArgumentException("Offer value cannot be negative");
                }
                return this;
            } catch (DateTimeParseException ex) {
                throw ex;
            }
        }

        public boolean promotionalAccessActive(LocalDate today) {
            if (!offerEnabled || !"FREE_ACCESS".equalsIgnoreCase(offerType)) {
                return false;
            }
            LocalDate start = parseDate(offerStartDate);
            LocalDate end = parseDate(offerEndDate);
            return (start == null || !today.isBefore(start))
                    && (end == null || !today.isAfter(end));
        }

        private static LocalDate parseDate(String value) {
            return value == null || value.isBlank() ? null : LocalDate.parse(value);
        }
    }

    private record Envelope<T>(boolean success, T data, String message) {
    }
}
