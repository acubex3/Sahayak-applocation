package com.sahayak.catalogue.web;

import com.sahayak.catalogue.domain.Availability;
import com.sahayak.catalogue.service.CatalogueService;
import com.sahayak.catalogue.web.dto.CatalogueDtos.CategoryDto;
import com.sahayak.catalogue.web.dto.CatalogueDtos.SahayakDetailDto;
import com.sahayak.catalogue.web.dto.CatalogueDtos.SahayakSummaryDto;
import com.sahayak.common.api.ApiResponse;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;

@RestController
@RequestMapping("/api/v1")
public class CatalogueController {

    private final CatalogueService catalogueService;

    public CatalogueController(CatalogueService catalogueService) {
        this.catalogueService = catalogueService;
    }

    @GetMapping("/categories")
    public ApiResponse<List<CategoryDto>> categories() {
        return ApiResponse.ok(catalogueService.categories());
    }

    @GetMapping("/sahayaks")
    public ApiResponse<List<SahayakSummaryDto>> sahayaks(
            @RequestParam(required = false) String categoryId,
            @RequestParam(required = false) String q,
            @RequestParam(required = false) Availability availability) {
        return ApiResponse.ok(catalogueService.listSahayaks(categoryId, q, availability));
    }

    @GetMapping("/sahayaks/{id}")
    public ApiResponse<SahayakDetailDto> sahayak(@PathVariable String id) {
        return ApiResponse.ok(catalogueService.sahayakDetails(id));
    }

    @GetMapping("/search/suggestions")
    public ApiResponse<List<String>> suggestions(@RequestParam(required = false) String q) {
        return ApiResponse.ok(catalogueService.suggestions(q));
    }
}
