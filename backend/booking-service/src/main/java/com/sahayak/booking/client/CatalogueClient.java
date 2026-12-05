package com.sahayak.booking.client;

import com.sahayak.common.error.ApiException;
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

    private final RestClient restClient;

    public CatalogueClient(RestClient catalogueRestClient) {
        this.restClient = catalogueRestClient;
    }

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
