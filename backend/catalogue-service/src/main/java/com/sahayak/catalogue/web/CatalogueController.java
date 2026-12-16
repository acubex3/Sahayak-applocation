package com.sahayak.catalogue.web;

import com.sahayak.catalogue.domain.Availability;
import com.sahayak.catalogue.service.CatalogueService;
import com.sahayak.catalogue.service.PartnerRateService;
import com.sahayak.catalogue.service.PartnerRateService.RatesDto;
import com.sahayak.catalogue.web.dto.CatalogueDtos.CategoryDto;
import com.sahayak.catalogue.web.dto.CatalogueDtos.ListingStatusDto;
import com.sahayak.catalogue.web.dto.CatalogueDtos.SahayakDetailDto;
import com.sahayak.catalogue.web.dto.CatalogueDtos.SahayakSummaryDto;
import com.sahayak.common.api.ApiResponse;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;
import java.util.UUID;

@RestController
@RequestMapping("/api/v1")
public class CatalogueController {

    private final CatalogueService catalogueService;
    private final PartnerRateService rates;

    public CatalogueController(CatalogueService catalogueService, PartnerRateService rates) {
        this.catalogueService = catalogueService;
        this.rates = rates;
    }

    @GetMapping("/sahayaks/me/rates")
    public ApiResponse<RatesDto> myRates(Authentication authentication) {
        return ApiResponse.ok(rates.list(authentication.getName()));
    }

    @PostMapping("/sahayaks/me/rates/{id}/accept")
    public ApiResponse<RatesDto> acceptRate(Authentication authentication, @PathVariable UUID id) {
        return ApiResponse.ok(rates.accept(authentication.getName(), id));
    }

    @PostMapping("/sahayaks/me/rates")
    public ApiResponse<RatesDto> setOwnRate(Authentication authentication,
                                            @jakarta.validation.Valid @org.springframework.web.bind.annotation.RequestBody
                                            PartnerRateService.ProposalRequest request) {
        return ApiResponse.ok(rates.setOwnPrice(authentication.getName(), request));
    }

    @DeleteMapping("/sahayaks/me/rates/{rateId}")
    public ApiResponse<Void> deleteRate(Authentication authentication, @PathVariable long rateId) {
        rates.deleteRate(authentication.getName(), rateId);
        return ApiResponse.ok(null);
    }

    @DeleteMapping("/sahayaks/me/rate-proposals/{proposalId}")
    public ApiResponse<Void> deleteRateProposal(Authentication authentication, @PathVariable UUID proposalId) {
        rates.deleteProposal(authentication.getName(), proposalId);
        return ApiResponse.ok(null);
    }

    @GetMapping("/categories")
    public ApiResponse<List<CategoryDto>> categories() {
        return ApiResponse.ok(catalogueService.categories());
    }

    @GetMapping("/sahayaks")
    public ApiResponse<List<SahayakSummaryDto>> sahayaks(
            @RequestParam(required = false) String categoryId,
            @RequestParam(required = false) String q,
            @RequestParam(required = false) Availability availability,
            @RequestParam(required = false) Double lat,
            @RequestParam(required = false) Double lng) {
        return ApiResponse.ok(catalogueService.listSahayaks(categoryId, q, availability, lat, lng));
    }

    @GetMapping("/sahayaks/{id}")
    public ApiResponse<SahayakDetailDto> sahayak(
            @PathVariable String id,
            @RequestParam(required = false) Double lat,
            @RequestParam(required = false) Double lng) {
        return ApiResponse.ok(catalogueService.sahayakDetails(id, lat, lng));
    }

    @GetMapping("/search/suggestions")
    public ApiResponse<List<String>> suggestions(@RequestParam(required = false) String q) {
        return ApiResponse.ok(catalogueService.suggestions(q));
    }

    @GetMapping("/sahayaks/me/listing")
    public ApiResponse<ListingStatusDto> myListing(Authentication authentication) {
        return ApiResponse.ok(catalogueService.listingStatus(authentication.getName()));
    }

    @PostMapping("/sahayaks/me/heartbeat")
    public ApiResponse<Void> heartbeat(Authentication authentication) {
        catalogueService.heartbeat(authentication.getName());
        return ApiResponse.ok(null);
    }

    @PostMapping("/sahayaks/me/accept")
    public ApiResponse<ListingStatusDto> acceptListing(Authentication authentication) {
        return ApiResponse.ok(catalogueService.acceptListing(authentication.getName()),
                "Listing is now live");
    }
}
