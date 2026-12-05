package com.sahayak.catalogue.web;

import com.sahayak.catalogue.service.FavouriteService;
import com.sahayak.catalogue.web.dto.CatalogueDtos.SahayakSummaryDto;
import com.sahayak.common.api.ApiResponse;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;
import java.util.UUID;

@RestController
@RequestMapping("/api/v1/favourites")
public class FavouriteController {

    private final FavouriteService favouriteService;

    public FavouriteController(FavouriteService favouriteService) {
        this.favouriteService = favouriteService;
    }

    @GetMapping
    public ApiResponse<List<SahayakSummaryDto>> list(Authentication authentication) {
        return ApiResponse.ok(favouriteService.list(currentUserId(authentication)));
    }

    @PutMapping("/{sahayakId}")
    public ApiResponse<Void> add(Authentication authentication, @PathVariable String sahayakId) {
        favouriteService.add(currentUserId(authentication), sahayakId);
        return ApiResponse.ok(null, "Added to favourites");
    }

    @DeleteMapping("/{sahayakId}")
    public ApiResponse<Void> remove(Authentication authentication, @PathVariable String sahayakId) {
        favouriteService.remove(currentUserId(authentication), sahayakId);
        return ApiResponse.ok(null, "Removed from favourites");
    }

    private static UUID currentUserId(Authentication authentication) {
        return UUID.fromString(authentication.getName());
    }
}
