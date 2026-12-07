package com.sahayak.admin.client;

import com.sahayak.admin.client.AuthPartnerClient.PartnerDto;
import com.sahayak.common.error.ApiException;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Component;
import org.springframework.web.client.RestClient;
import org.springframework.web.client.RestClientException;

/** Publishes an approved partner into catalogue-service, where the listing stays hidden until accepted. */
@Component
public class CatalogueListingClient {

    private static final String TOKEN_HEADER = "X-Internal-Token";

    private record PublishBody(String id, String name, String categoryId, Double latitude, Double longitude) {
    }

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
}
