package com.sahayak.catalogue.web;

import com.sahayak.catalogue.service.CatalogueService;
import com.sahayak.catalogue.service.PartnerRateService;
import com.sahayak.catalogue.service.PartnerRateService.ProposalDto;
import com.sahayak.catalogue.service.PartnerRateService.ProposalRequest;
import com.sahayak.catalogue.service.PartnerRateService.RatesDto;
import com.sahayak.catalogue.web.dto.CatalogueDtos.ListingStatusDto;
import com.sahayak.catalogue.web.dto.CatalogueDtos.PartnerListingRequest;
import com.sahayak.common.api.ApiResponse;
import com.sahayak.common.error.ApiException;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import com.sahayak.catalogue.service.CatalogueService.ReviewRequest;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestHeader;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import jakarta.validation.Valid;

/** Called by admin-service only. Not routed through the gateway. */
@RestController
@RequestMapping("/internal/v1/listings")
public class InternalListingController {

    private static final String TOKEN_HEADER = "X-Internal-Token";

    private final CatalogueService catalogueService;
    private final String internalToken;
    private final PartnerRateService rates;

    public InternalListingController(CatalogueService catalogueService,
                                     @Value("${sahayak.internal.token}") String internalToken,
                                     PartnerRateService rates) {
        this.catalogueService = catalogueService;
        this.internalToken = internalToken;
        this.rates = rates;
    }

    @GetMapping("/{id}/rates")
    public ApiResponse<RatesDto> rates(@RequestHeader(value = TOKEN_HEADER, required = false) String token,
                                      @PathVariable String id) {
        requireInternalToken(token);
        return ApiResponse.ok(rates.list(id));
    }

    @PostMapping("/{id}/rates")
    public ApiResponse<ProposalDto> propose(@RequestHeader(value = TOKEN_HEADER, required = false) String token,
                                             @PathVariable String id, @Valid @RequestBody ProposalRequest request) {
        requireInternalToken(token);
        return ApiResponse.ok(rates.propose(id, request));
    }

    @PostMapping
    public ApiResponse<ListingStatusDto> publish(
            @RequestHeader(value = TOKEN_HEADER, required = false) String token,
            @RequestBody PartnerListingRequest request) {
        requireInternalToken(token);
        return ApiResponse.ok(catalogueService.publishPartnerListing(request));
    }

    @DeleteMapping("/{id}")
    public ApiResponse<Void> delete(
            @RequestHeader(value = TOKEN_HEADER, required = false) String token,
            @PathVariable String id) {
        requireInternalToken(token);
        catalogueService.deletePartnerListing(id);
        return ApiResponse.ok(null);
    }

    @PutMapping("/{id}/reviews")
    public ApiResponse<Void> review(@RequestHeader(value = TOKEN_HEADER, required = false) String token,
                                    @PathVariable String id, @RequestBody ReviewRequest request) {
        requireInternalToken(token);
        catalogueService.recordReview(id, request);
        return ApiResponse.ok(null);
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
