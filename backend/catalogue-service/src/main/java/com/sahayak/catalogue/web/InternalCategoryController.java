package com.sahayak.catalogue.web;

import com.sahayak.catalogue.service.CategoryAdminService;
import com.sahayak.catalogue.service.CategoryAdminService.AdminCategoryDto;
import com.sahayak.common.api.ApiResponse;
import com.sahayak.common.error.ApiException;
import jakarta.validation.Valid;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.web.bind.annotation.PatchMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestHeader;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.util.List;

/** Called by admin-service only. Not routed through the gateway. */
@RestController
@RequestMapping("/internal/v1/categories")
public class InternalCategoryController {

    public record ServiceChargeRequest(@NotNull @Min(0) @Max(50000) Integer serviceCharge) {}
    public record CreateCategoryRequest(@NotBlank @Size(max = 120) String name,
                                        @Size(max = 500) String description,
                                        @Size(max = 50) List<@NotBlank @Size(max = 120) String> subcategories) {}
    public record CategoryStatusRequest(@NotNull Boolean active) {}

    private static final String TOKEN_HEADER = "X-Internal-Token";

    private final CategoryAdminService service;
    private final String internalToken;

    public InternalCategoryController(CategoryAdminService service,
                                      @Value("${sahayak.internal.token}") String internalToken) {
        this.service = service;
        this.internalToken = internalToken;
    }

    @GetMapping
    public ApiResponse<List<AdminCategoryDto>> list(
            @RequestHeader(value = TOKEN_HEADER, required = false) String token) {
        requireInternalToken(token);
        return ApiResponse.ok(service.list());
    }

    @PutMapping("/{id}/service-charge")
    public ApiResponse<AdminCategoryDto> updateCharge(
            @RequestHeader(value = TOKEN_HEADER, required = false) String token,
            @PathVariable String id, @Valid @RequestBody ServiceChargeRequest request) {
        requireInternalToken(token);
        return ApiResponse.ok(service.updateServiceCharge(id, request.serviceCharge()));
    }

    @PostMapping
    public ApiResponse<AdminCategoryDto> create(
            @RequestHeader(value = TOKEN_HEADER, required = false) String token,
            @Valid @RequestBody CreateCategoryRequest request) {
        requireInternalToken(token);
        return ApiResponse.ok(service.create(request.name(), request.description(), request.subcategories()));
    }

    @PatchMapping("/{id}/status")
    public ApiResponse<AdminCategoryDto> updateStatus(
            @RequestHeader(value = TOKEN_HEADER, required = false) String token,
            @PathVariable String id, @Valid @RequestBody CategoryStatusRequest request) {
        requireInternalToken(token);
        return ApiResponse.ok(service.updateActive(id, request.active()));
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
