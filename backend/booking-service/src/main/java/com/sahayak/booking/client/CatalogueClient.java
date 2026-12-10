package com.sahayak.booking.client;

import com.sahayak.common.error.ApiException;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.core.ParameterizedTypeReference;
import org.springframework.http.HttpStatus;
import org.springframework.http.HttpStatusCode;
import org.springframework.http.ResponseEntity;
import org.springframework.stereotype.Component;
import org.springframework.web.client.RestClient;
import org.springframework.web.client.RestClientException;

import java.util.List;
import java.util.Optional;

/**
 * Reads sahayak listings from the catalogue service to snapshot names and prices into bookings.
 */
@Component
public class CatalogueClient {

    private static final Logger log = LoggerFactory.getLogger(CatalogueClient.class);

    private final RestClient restClient;
    private final String internalToken;

    public CatalogueClient(RestClient catalogueRestClient, @Value("${sahayak.internal.token:}") String internalToken) {
        this.restClient = catalogueRestClient;
        this.internalToken = internalToken;
    }

    /** Best effort: a failed push must never block the booking flow. */
    public void publishReview(String sahayakId, String bookingId, String reviewerName, int rating, String comment) {
        try {
            restClient.put().uri("/internal/v1/listings/{id}/reviews", sahayakId)
                    .header("X-Internal-Token", internalToken)
                    .body(new ReviewPush(bookingId, reviewerName, rating, comment))
                    .retrieve()
                    .toBodilessEntity();
        } catch (RuntimeException ex) {
            log.warn("Could not publish review for booking {}: {}", bookingId, ex.getMessage());
        }
    }

    public record ReviewPush(String bookingId, String reviewerName, int rating, String comment) {}

    public Optional<SahayakDetail> findSahayak(String sahayakId) {
        return fetch("/api/v1/sahayaks/{id}", sahayakId, new ParameterizedTypeReference<Envelope<SahayakDetail>>() {});
    }

    public Optional<String> categoryName(String categoryId) {
        return fetch("/api/v1/categories", null, new ParameterizedTypeReference<Envelope<List<Category>>>() {})
                .flatMap(categories -> categories.stream()
                        .filter(c -> c.id().equals(categoryId))
                        .map(Category::name)
                        .findFirst());
    }

    private <T> Optional<T> fetch(String path, String pathVariable, ParameterizedTypeReference<Envelope<T>> type) {
        ResponseEntity<Envelope<T>> response;
        try {
            var request = pathVariable == null
                    ? restClient.get().uri(path)
                    : restClient.get().uri(path, pathVariable);
            response = request.retrieve()
                    .onStatus(HttpStatusCode::isError, (req, res) -> { })
                    .toEntity(type);
        } catch (RestClientException ex) {
            throw new ApiException(HttpStatus.SERVICE_UNAVAILABLE, "Catalogue service is unavailable");
        }
        if (response.getStatusCode().value() == HttpStatus.NOT_FOUND.value()) {
            return Optional.empty();
        }
        if (!response.getStatusCode().is2xxSuccessful()) {
            throw new ApiException(HttpStatus.SERVICE_UNAVAILABLE, "Catalogue service returned " + response.getStatusCode().value());
        }
        Envelope<T> body = response.getBody();
        return Optional.ofNullable(body == null ? null : body.data());
    }

    public record Envelope<T>(boolean success, T data, String message) {}

    public record SahayakDetail(Summary summary, List<Rate> rates) {}

    public record Summary(String id, String name, String title, String categoryId) {}

    public record Rate(String title, String subtitle, int price) {}

    public record Category(String id, String name) {}
}
