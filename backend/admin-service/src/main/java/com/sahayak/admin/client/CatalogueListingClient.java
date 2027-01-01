package com.sahayak.admin.client;

import com.sahayak.admin.client.AuthPartnerClient.PartnerDto;
import com.sahayak.common.error.ApiException;
import com.fasterxml.jackson.databind.JsonNode;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Component;
import org.springframework.web.client.RestClient;
import org.springframework.web.client.RestClientException;
import org.springframework.web.client.RestClientResponseException;
import org.springframework.core.ParameterizedTypeReference;

import java.util.Map;
import java.util.List;

/** Publishes an approved partner into catalogue-service, where the listing stays hidden until accepted. */
@Component
public class CatalogueListingClient {

    private static final String TOKEN_HEADER = "X-Internal-Token";

    private record PublishBody(String id, String name, String categoryId, Double latitude, Double longitude) {
    }
    private record Envelope(boolean success, JsonNode data, String message) {}
    private static final ParameterizedTypeReference<Envelope> ENVELOPE =
            new ParameterizedTypeReference<>() {};

    private final RestClient rest;
    private final String internalToken;

    public CatalogueListingClient(@Value("${sahayak.catalogue.base-url}") String baseUrl,
                                  @Value("${sahayak.internal.token}") String internalToken) {
        this.rest = RestClient.builder().baseUrl(baseUrl).build();
        this.internalToken = internalToken;
    }

    public void publish(PartnerDto partner) {
        if (partner.categoryId() == null || partner.categoryId().isBlank()) {
            throw ApiException.badRequest(
                    "This partner has not chosen a service category. Ask them to register again.");
        }
        try {
            rest.post()
                    .uri("/internal/v1/listings")
                    .header(TOKEN_HEADER, internalToken)
                    .body(new PublishBody(partner.id().toString(), partner.name(), partner.categoryId(),
                            partner.latitude(), partner.longitude()))
                    .retrieve()
                    .toBodilessEntity();
        } catch (RestClientException e) {
            throw new ApiException(HttpStatus.BAD_GATEWAY,
                    "Could not publish the sahayak listing. Partner was not approved, please retry.");
        }
    }

    public void unpublish(String id) {
        try {
            rest.delete()
                    .uri("/internal/v1/listings/{id}", id)
                    .header(TOKEN_HEADER, internalToken)
                    .retrieve()
                    .toBodilessEntity();
        } catch (RestClientException e) {
            throw new ApiException(HttpStatus.BAD_GATEWAY,
                    "Could not remove the Sahayak listing. Account was not deleted; please retry.");
        }
    }

    public JsonNode rates(String id) {
        try {
            return data(rest.get().uri("/internal/v1/listings/{id}/rates", id)
                    .header(TOKEN_HEADER, internalToken).retrieve().body(ENVELOPE));
        } catch (RestClientResponseException e) {
            throw rateError(e);
        } catch (RestClientException e) {
            throw new ApiException(HttpStatus.SERVICE_UNAVAILABLE, "Catalogue service is unavailable");
        }
    }

    public JsonNode proposeRate(String id, String title, String subtitle, int price) {
        try {
            return data(rest.post().uri("/internal/v1/listings/{id}/rates", id)
                    .header(TOKEN_HEADER, internalToken)
                    .body(Map.of("title", title, "subtitle", subtitle, "price", price))
                    .retrieve().body(ENVELOPE));
        } catch (RestClientResponseException e) {
            throw rateError(e);
        } catch (RestClientException e) {
            throw new ApiException(HttpStatus.SERVICE_UNAVAILABLE, "Catalogue service is unavailable");
        }
    }

    public JsonNode categories() {
        try {
            return data(rest.get().uri("/internal/v1/categories")
                    .header(TOKEN_HEADER, internalToken).retrieve().body(ENVELOPE));
        } catch (RestClientResponseException e) {
            throw rateError(e);
        } catch (RestClientException e) {
            throw new ApiException(HttpStatus.SERVICE_UNAVAILABLE, "Catalogue service is unavailable");
        }
    }

    public JsonNode updateServiceCharge(String categoryId, int serviceCharge) {
        try {
            return data(rest.put().uri("/internal/v1/categories/{id}/service-charge", categoryId)
                    .header(TOKEN_HEADER, internalToken)
                    .body(Map.of("serviceCharge", serviceCharge))
                    .retrieve().body(ENVELOPE));
        } catch (RestClientResponseException e) {
            if (e.getStatusCode().value() == 404) throw ApiException.notFound("Category not found");
            throw rateError(e);
        } catch (RestClientException e) {
            throw new ApiException(HttpStatus.SERVICE_UNAVAILABLE, "Catalogue service is unavailable");
        }
    }

    public JsonNode createCategory(String name, String description, List<String> subcategories) {
        try {
            return data(rest.post().uri("/internal/v1/categories")
                    .header(TOKEN_HEADER, internalToken)
                    .body(Map.of("name", name, "description", description, "subcategories", subcategories))
                    .retrieve().body(ENVELOPE));
        } catch (RestClientResponseException e) {
            throw rateError(e);
        } catch (RestClientException e) {
            throw new ApiException(HttpStatus.SERVICE_UNAVAILABLE, "Catalogue service is unavailable");
        }
    }

    public JsonNode updateCategoryStatus(String categoryId, boolean active) {
        try {
            return data(rest.patch().uri("/internal/v1/categories/{id}/status", categoryId)
                    .header(TOKEN_HEADER, internalToken)
                    .body(Map.of("active", active))
                    .retrieve().body(ENVELOPE));
        } catch (RestClientResponseException e) {
            if (e.getStatusCode().value() == 404) throw ApiException.notFound("Category not found");
            throw rateError(e);
        } catch (RestClientException e) {
            throw new ApiException(HttpStatus.SERVICE_UNAVAILABLE, "Catalogue service is unavailable");
        }
    }

    private JsonNode data(Envelope envelope) {
        if (envelope == null || !envelope.success() || envelope.data() == null) {
            throw new ApiException(HttpStatus.BAD_GATEWAY, "Unexpected response from catalogue service");
        }
        return envelope.data();
    }

    private ApiException rateError(RestClientResponseException e) {
        if (e.getStatusCode().value() == 404) return ApiException.notFound("Listing not found");
        if (e.getStatusCode().value() == 400) return ApiException.badRequest("Invalid service rate");
        return new ApiException(HttpStatus.BAD_GATEWAY, "Catalogue service error");
    }
}
