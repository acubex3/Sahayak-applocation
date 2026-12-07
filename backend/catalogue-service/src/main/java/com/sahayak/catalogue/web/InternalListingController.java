package com.sahayak.catalogue.web;

import com.sahayak.catalogue.service.CatalogueService;
import com.sahayak.catalogue.web.dto.CatalogueDtos.ListingStatusDto;
import com.sahayak.catalogue.web.dto.CatalogueDtos.PartnerListingRequest;
import com.sahayak.common.api.ApiResponse;
import com.sahayak.common.error.ApiException;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestHeader;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;

/** Called by admin-service only. Not routed through the gateway. */
@RestController
@RequestMapping("/internal/v1/listings")
public class InternalListingController {

    private static final String TOKEN_HEADER = "X-Internal-Token";

    private final CatalogueService catalogueService;
    private final String internalToken;

    public InternalListingController(CatalogueService catalogueService,
                                     @Value("${sahayak.internal.token}") String internalToken) {
        this.catalogueService = catalogueService;
        this.internalToken = internalToken;
    }

    @PostMapping
    public ApiResponse<ListingStatusDto> publish(
            @RequestHeader(value = TOKEN_HEADER, required = false) String token,
            @RequestBody PartnerListingRequest request) {
        requireInternalToken(token);
        return ApiResponse.ok(catalogueService.publishPartnerListing(request));
    }

    private void requireInternalToken(String token) {
        boolean valid = token != null && internalToken != null && !internalToken.isBlank()
                && MessageDigest.isEqual(token.getBytes(StandardCharsets.UTF_8),
                internalToken.getBytes(StandardCharsets.UTF_8));
        if (!valid) {
            throw ApiException.unauthorized("Invalid internal token");
        }
    }
}
