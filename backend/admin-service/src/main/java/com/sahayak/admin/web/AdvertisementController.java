package com.sahayak.admin.web;

import com.sahayak.admin.domain.AdminWorkspace;
import com.sahayak.admin.security.AdminJwtService.AdminPrincipal;
import com.sahayak.admin.service.AdminAccess;
import com.sahayak.admin.service.AdvertisementService;
import com.sahayak.admin.web.dto.AdvertisementDtos.AdvertisementDto;
import com.sahayak.admin.web.dto.AdvertisementDtos.AdvertisementRequest;
import com.sahayak.common.api.ApiResponse;
import jakarta.validation.Valid;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import java.time.Instant;
import java.util.List;
import java.util.UUID;

@RestController
public class AdvertisementController {
    private final AdvertisementService advertisements;
    private final AdminAccess access;

    public AdvertisementController(AdvertisementService advertisements, AdminAccess access) {
        this.advertisements = advertisements;
        this.access = access;
    }

    @GetMapping("/api/v1/advertisements")
    public ApiResponse<List<AdvertisementDto>> activeAds(@RequestParam String position) {
        return ApiResponse.ok(advertisements.activeAt(position, Instant.now()));
    }

    @PostMapping("/api/v1/advertisements/{id}/impression")
    public ApiResponse<Void> impression(@PathVariable UUID id) {
        advertisements.trackImpression(id, Instant.now());
        return ApiResponse.ok(null);
    }

    @PostMapping("/api/v1/advertisements/{id}/click")
    public ApiResponse<Void> click(@PathVariable UUID id) {
        advertisements.trackClick(id, Instant.now());
        return ApiResponse.ok(null);
    }

    @GetMapping("/api/v1/admin/advertisements")
    public ApiResponse<List<AdvertisementDto>> adminList(@AuthenticationPrincipal AdminPrincipal principal) {
        access.require(principal, AdminWorkspace.SUPER_ADMIN);
        return ApiResponse.ok(advertisements.listAdmin());
    }

    @PostMapping("/api/v1/admin/advertisements")
    public ApiResponse<AdvertisementDto> create(@AuthenticationPrincipal AdminPrincipal principal,
                                                @Valid @RequestBody AdvertisementRequest request) {
        access.require(principal, AdminWorkspace.SUPER_ADMIN);
        return ApiResponse.ok(advertisements.create(request, principal), "Advertisement created");
    }

    @PutMapping("/api/v1/admin/advertisements/{id}")
    public ApiResponse<AdvertisementDto> update(@AuthenticationPrincipal AdminPrincipal principal,
                                                @PathVariable UUID id,
                                                @Valid @RequestBody AdvertisementRequest request) {
        access.require(principal, AdminWorkspace.SUPER_ADMIN);
        return ApiResponse.ok(advertisements.update(id, request, principal), "Advertisement updated");
    }

    @PostMapping("/api/v1/admin/advertisements/{id}/enabled")
    public ApiResponse<AdvertisementDto> setEnabled(@AuthenticationPrincipal AdminPrincipal principal,
                                                     @PathVariable UUID id,
                                                     @RequestParam boolean enabled) {
        access.require(principal, AdminWorkspace.SUPER_ADMIN);
        return ApiResponse.ok(advertisements.setEnabled(id, enabled, principal));
    }

    @DeleteMapping("/api/v1/admin/advertisements/{id}")
    public ApiResponse<Void> delete(@AuthenticationPrincipal AdminPrincipal principal, @PathVariable UUID id) {
        access.require(principal, AdminWorkspace.SUPER_ADMIN);
        advertisements.delete(id, principal);
        return ApiResponse.ok(null, "Advertisement deleted");
    }
}
