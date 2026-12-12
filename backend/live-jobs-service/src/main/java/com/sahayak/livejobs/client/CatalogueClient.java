package com.sahayak.livejobs.client;

import com.sahayak.common.error.ApiException;
import org.springframework.core.ParameterizedTypeReference;
import org.springframework.http.HttpStatus;
import org.springframework.http.HttpStatusCode;
import org.springframework.http.ResponseEntity;
import org.springframework.stereotype.Component;
import org.springframework.web.client.RestClient;
import org.springframework.web.client.RestClientException;

import java.math.BigDecimal;
import java.util.List;
import java.util.Optional;

@Component
public class CatalogueClient {

    private final RestClient client;

    public CatalogueClient(RestClient catalogueRestClient) {
        this.client = catalogueRestClient;
    }

    public Optional<SahayakProfile> findSahayak(String id) {
        ResponseEntity<Envelope<SahayakProfile>> response;
        try {
            response = client.get()
                    .uri("/api/v1/sahayaks/{id}", id)
                    .retrieve()
                    .onStatus(HttpStatusCode::isError, (request, result) -> {
                    })
                    .toEntity(new ParameterizedTypeReference<>() {
                    });
        } catch (RestClientException ex) {
            throw new ApiException(HttpStatus.SERVICE_UNAVAILABLE, "Catalogue service is unavailable");
        }
        if (response.getStatusCode().value() == HttpStatus.NOT_FOUND.value()) {
            return Optional.empty();
        }
        if (!response.getStatusCode().is2xxSuccessful() || response.getBody() == null) {
            throw new ApiException(HttpStatus.SERVICE_UNAVAILABLE,
                    "Catalogue service returned " + response.getStatusCode().value());
        }
        return Optional.ofNullable(response.getBody().data());
    }

    public record Envelope<T>(boolean success, T data, String message) {
    }

    public record SahayakProfile(Summary summary, String about, List<String> skills) {
    }

    public record Summary(String id, String name, String title, String shortTitle, String categoryId,
                          int experienceYears, BigDecimal rating, int reviewCount, boolean verified, int jobsDone) {
    }
}
