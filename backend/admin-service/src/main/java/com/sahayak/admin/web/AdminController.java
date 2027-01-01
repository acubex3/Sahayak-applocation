package com.sahayak.admin.web;

import com.sahayak.admin.client.AuthPartnerClient;
import com.sahayak.admin.client.AuthPartnerClient.PartnerDto;
import org.springframework.http.ResponseEntity;
import org.springframework.http.HttpHeaders;
import org.springframework.http.MediaType;
import com.sahayak.admin.client.CatalogueListingClient;
import com.fasterxml.jackson.databind.JsonNode;
import com.sahayak.admin.domain.AdminActivity;
import com.sahayak.admin.domain.AdminWorkspace;
import com.sahayak.admin.domain.NotificationAudience;
import com.sahayak.admin.repository.AdminActivityRepository;
import com.sahayak.admin.security.AdminJwtService.AdminPrincipal;
import com.sahayak.admin.service.AdminAccess;
import com.sahayak.admin.service.AdminNotificationService;
import com.sahayak.admin.service.PartnerAdminService;
import com.sahayak.common.api.ApiResponse;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.Max;
import lombok.RequiredArgsConstructor;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.PatchMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;
import java.util.UUID;

@RestController
@RequestMapping("/api/v1/admin")
@RequiredArgsConstructor
public class AdminController {

    public record RejectRequest(@NotBlank @Size(max = 500) String reason) {
    }
    public record ServiceChargeRequest(@NotNull @Min(0) @Max(50000) Integer serviceCharge) {}
    public record CreateCategoryRequest(@NotBlank @Size(max = 120) String name,
                                        @Size(max = 500) String description,
                                        @Size(max = 50) List<@NotBlank @Size(max = 120) String> subcategories) {}
    public record CategoryStatusRequest(@NotNull Boolean active) {}
    public record RateRequest(@NotBlank @Size(max = 160) String title,
                              @Size(max = 255) String subtitle,
                              @NotNull @Min(0) @Max(50000) Integer price) {}
    public record PartnerCredentialsRequest(@Size(max = 32) String mobile,
                                            @Size(max = 72) String password) {}
    public record CreatePartnerRequest(@NotBlank @Size(max = 120) String name,
                                       @NotBlank @Size(max = 32) String mobile,
                                       @NotBlank @Size(max = 255) String email,
                                       @NotBlank @Size(max = 72) String password,
                                       @NotBlank @Size(max = 64) String categoryId,
                                       @Size(max = 120) String shopName,
                                       @Size(max = 255) String address) {}
    public record PartnerProfileRequest(@NotBlank @Size(max = 120) String name,
                                        @NotBlank @Size(max = 255) String email,
                                        @Size(max = 120) String shopName,
                                        @Size(max = 255) String address) {}

    public record NotificationBroadcastRequest(
            @NotNull NotificationAudience audience,
            @NotBlank @Size(max = 160) String title,
            @NotBlank @Size(max = 1000) String body) {
    }

    public record TechnicalErrorUpdate(@Size(max = 120) String assignedTo,
                                       @Size(max = 32) String status,
                                       @Size(max = 2000) String note) {}
    public record CrmFollowUpUpdate(@NotBlank @Size(max = 32) String status) {}

    private static final AdminWorkspace[] PARTNER_WORKSPACES = {
            AdminWorkspace.SUPER_ADMIN, AdminWorkspace.VERIFICATION_EXEC};

    private final PartnerAdminService service;
    private final AdminAccess access;
    private final AdminNotificationService notifications;
    private final AdminActivityRepository activity;
    private final CatalogueListingClient catalogue;
    private final AuthPartnerClient authPartners;

    @GetMapping("/partners/{id}/photo")
    public ResponseEntity<byte[]> partnerPhoto(@AuthenticationPrincipal AdminPrincipal admin, @PathVariable UUID id) {
        access.require(admin, PARTNER_WORKSPACES);
        AuthPartnerClient.Photo photo = authPartners.photo(id);
        return ResponseEntity.ok()
                .header("Content-Type", photo.contentType())
                .header("Cache-Control", "private, no-store")
                .body(photo.bytes());
    }

    @GetMapping("/partners/{id}/id-proof")
    public ResponseEntity<byte[]> partnerIdProof(@AuthenticationPrincipal AdminPrincipal admin,
                                                  @PathVariable UUID id) {
        access.require(admin, PARTNER_WORKSPACES);
        AuthPartnerClient.Document document = authPartners.idProof(id);
        return ResponseEntity.ok()
                .header(HttpHeaders.CACHE_CONTROL, "private, no-store")
                .header(HttpHeaders.CONTENT_DISPOSITION, "inline")
                .contentType(MediaType.parseMediaType(document.contentType()))
                .body(document.bytes());
    }

    @GetMapping("/dashboard")
    public ApiResponse<PartnerAdminService.Dashboard> dashboard(@AuthenticationPrincipal AdminPrincipal admin) {
        access.require(admin, AdminWorkspace.SUPER_ADMIN);
        return ApiResponse.ok(service.dashboard());
    }

    @GetMapping("/partners")
    public ApiResponse<List<PartnerDto>> partners(@AuthenticationPrincipal AdminPrincipal admin,
                                                  @RequestParam(required = false) String status) {
        access.require(admin, PARTNER_WORKSPACES);
        return ApiResponse.ok(service.list(status));
    }

    @PostMapping("/partners")
    public ApiResponse<PartnerDto> createPartner(@AuthenticationPrincipal AdminPrincipal admin,
                                                 @Valid @RequestBody CreatePartnerRequest request) {
        access.require(admin, AdminWorkspace.SUPER_ADMIN);
        return ApiResponse.ok(service.create(admin, request.name(), request.mobile(), request.email(),
                request.password(), request.categoryId(), request.shopName(), request.address()),
                "Sahayak account created pending mobile verification and admin approval");
    }

    @PutMapping("/partners/{id}/profile")
    public ApiResponse<PartnerDto> updatePartnerProfile(@AuthenticationPrincipal AdminPrincipal admin,
                                                        @PathVariable UUID id,
                                                        @Valid @RequestBody PartnerProfileRequest request) {
        access.require(admin, AdminWorkspace.SUPER_ADMIN);
        return ApiResponse.ok(service.updateProfile(admin, id, request.name(), request.email(),
                request.shopName(), request.address()), "Sahayak profile updated");
    }

    @GetMapping("/categories")
    public ApiResponse<JsonNode> categories(@AuthenticationPrincipal AdminPrincipal admin) {
        access.require(admin, AdminWorkspace.SUPER_ADMIN);
        return ApiResponse.ok(catalogue.categories());
    }

    @PutMapping("/categories/{id}/service-charge")
    public ApiResponse<JsonNode> updateServiceCharge(@AuthenticationPrincipal AdminPrincipal admin,
                                                     @PathVariable String id,
                                                     @Valid @RequestBody ServiceChargeRequest request) {
        access.require(admin, AdminWorkspace.SUPER_ADMIN);
        JsonNode result = catalogue.updateServiceCharge(id, request.serviceCharge());
        activity.save(new AdminActivity(admin.id(), admin.email(), "CATEGORY_CHARGE_UPDATED", "CATEGORY",
                id, "serviceCharge=" + request.serviceCharge()));
        return ApiResponse.ok(result, "Service charge updated");
    }

    @PostMapping("/categories")
    public ApiResponse<JsonNode> createCategory(@AuthenticationPrincipal AdminPrincipal admin,
                                                @Valid @RequestBody CreateCategoryRequest request) {
        access.require(admin, AdminWorkspace.SUPER_ADMIN);
        JsonNode result = catalogue.createCategory(request.name().trim(),
                request.description() == null ? "" : request.description().trim(),
                request.subcategories() == null ? List.of() : request.subcategories());
        activity.save(new AdminActivity(admin.id(), admin.email(), "CATEGORY_CREATED", "CATEGORY",
                result.path("id").asText(""), request.name().trim()));
        return ApiResponse.ok(result, "Category created");
    }

    @PatchMapping("/categories/{id}/status")
    public ApiResponse<JsonNode> updateCategoryStatus(@AuthenticationPrincipal AdminPrincipal admin,
                                                      @PathVariable String id,
                                                      @Valid @RequestBody CategoryStatusRequest request) {
        access.require(admin, AdminWorkspace.SUPER_ADMIN);
        JsonNode result = catalogue.updateCategoryStatus(id, request.active());
        activity.save(new AdminActivity(admin.id(), admin.email(), "CATEGORY_STATUS_UPDATED", "CATEGORY",
                id, "active=" + request.active()));
        return ApiResponse.ok(result, request.active() ? "Category activated" : "Category deactivated");
    }

    @GetMapping("/partners/{id}/rates")
    public ApiResponse<JsonNode> rates(@AuthenticationPrincipal AdminPrincipal admin, @PathVariable UUID id) {
        access.require(admin, AdminWorkspace.SUPER_ADMIN);
        return ApiResponse.ok(catalogue.rates(id.toString()));
    }

    @PostMapping("/partners/{id}/rates")
    public ApiResponse<JsonNode> proposeRate(@AuthenticationPrincipal AdminPrincipal admin, @PathVariable UUID id,
                                              @Valid @RequestBody RateRequest request) {
        access.require(admin, AdminWorkspace.SUPER_ADMIN);
        JsonNode result = catalogue.proposeRate(id.toString(), request.title().trim(),
                request.subtitle() == null ? "" : request.subtitle().trim(), request.price());
        activity.save(new AdminActivity(admin.id(), admin.email(), "PARTNER_RATE_PROPOSED", "PARTNER",
                id.toString(), request.title().trim()));
        return ApiResponse.ok(result, "Rate proposed for partner approval");
    }

    @PostMapping("/partners/{id}/approve")
    public ApiResponse<PartnerDto> approve(@AuthenticationPrincipal AdminPrincipal admin, @PathVariable UUID id) {
        access.require(admin, PARTNER_WORKSPACES);
        return ApiResponse.ok(service.approve(admin, id), "Partner approved");
    }

    @PostMapping("/partners/{id}/reject")
    public ApiResponse<PartnerDto> reject(@AuthenticationPrincipal AdminPrincipal admin,
                                          @PathVariable UUID id,
                                          @Valid @RequestBody RejectRequest request) {
        access.require(admin, PARTNER_WORKSPACES);
        return ApiResponse.ok(service.reject(admin, id, request.reason()), "Partner rejected");
    }

    @PatchMapping("/partners/{id}/credentials")
    public ApiResponse<PartnerDto> updatePartnerCredentials(@AuthenticationPrincipal AdminPrincipal admin,
                                                            @PathVariable UUID id,
                                                            @Valid @RequestBody PartnerCredentialsRequest request) {
        access.require(admin, AdminWorkspace.SUPER_ADMIN);
        return ApiResponse.ok(service.updateCredentials(admin, id, request.mobile(), request.password()),
                "Sahayak credentials updated");
    }

    @DeleteMapping("/partners/{id}")
    public ResponseEntity<Void> erasePartner(@AuthenticationPrincipal AdminPrincipal admin,
                                             @PathVariable UUID id) {
        access.require(admin, AdminWorkspace.SUPER_ADMIN);
        service.erase(admin, id);
        return ResponseEntity.noContent().build();
    }

    @GetMapping("/activity")
    public ApiResponse<PartnerAdminService.ActivityPage> activity(
            @AuthenticationPrincipal AdminPrincipal admin,
            @RequestParam(defaultValue = "0") int page,
            @RequestParam(defaultValue = "20") int size) {
        access.require(admin, AdminWorkspace.SUPER_ADMIN);
        return ApiResponse.ok(service.activity(page, size));
    }

    @PostMapping("/notifications")
    public ApiResponse<AdminNotificationService.BroadcastSummary> sendNotification(
            @AuthenticationPrincipal AdminPrincipal admin,
            @Valid @RequestBody NotificationBroadcastRequest request) {
        access.require(admin, AdminWorkspace.SUPER_ADMIN);
        AdminNotificationService.BroadcastSummary summary =
                notifications.send(request.audience(), request.title(), request.body(), admin.email());
        activity.save(new AdminActivity(admin.id(), admin.email(), "NOTIFICATION_SENT", "NOTIFICATION", "",
                "audience=" + request.audience() + ", recipients=" + summary.recipients()));
        return ApiResponse.ok(summary, "Notification sent");
    }

    @GetMapping("/notifications")
    public ApiResponse<List<com.sahayak.admin.domain.AdminNotificationBroadcast>> notificationHistory(
            @AuthenticationPrincipal AdminPrincipal admin) {
        access.require(admin, AdminWorkspace.SUPER_ADMIN);
        return ApiResponse.ok(notifications.history());
    }

    @GetMapping("/technical-errors")
    public ApiResponse<List<AdminActivity>> technicalErrors(@AuthenticationPrincipal AdminPrincipal admin) {
        access.require(admin, AdminWorkspace.SUPER_ADMIN);
        return ApiResponse.ok(activity.findAll().stream()
                .filter(item -> "TECH_ERROR".equals(item.getTargetType()))
                .toList());
    }

    @GetMapping("/technical-errors/{id}")
    public ApiResponse<AdminActivity> technicalError(@AuthenticationPrincipal AdminPrincipal admin,
                                                      @PathVariable String id) {
        access.require(admin, AdminWorkspace.SUPER_ADMIN);
        return ApiResponse.ok(activity.findAll().stream()
                .filter(item -> "TECH_ERROR".equals(item.getTargetType()) && id.equals(item.getTargetId()))
                .findFirst().orElseThrow(() -> com.sahayak.common.error.ApiException.notFound("Technical error not found")));
    }

    @PatchMapping("/technical-errors/{id}")
    public ApiResponse<AdminActivity> updateTechnicalError(@AuthenticationPrincipal AdminPrincipal admin,
                                                           @PathVariable String id,
                                                           @Valid @RequestBody TechnicalErrorUpdate request) {
        access.require(admin, AdminWorkspace.SUPER_ADMIN);
        activity.save(new AdminActivity(admin.id(), admin.email(), "TECH_ERROR_UPDATED", "TECH_ERROR", id,
                "status=" + request.status() + ", assignedTo=" + request.assignedTo()
                        + ", note=" + request.note()));
        return technicalError(admin, id);
    }

    @GetMapping("/crm/reviews")
    public ApiResponse<List<AdminActivity>> crmReviews(@AuthenticationPrincipal AdminPrincipal admin) {
        access.require(admin, AdminWorkspace.SUPER_ADMIN);
        return ApiResponse.ok(activity.findAll().stream()
                .filter(item -> "CRM_REVIEW".equals(item.getTargetType())).toList());
    }

    @PatchMapping("/crm/reviews/{id}")
    public ApiResponse<AdminActivity> updateCrmReview(@AuthenticationPrincipal AdminPrincipal admin,
                                                       @PathVariable String id,
                                                       @Valid @RequestBody CrmFollowUpUpdate request) {
        access.require(admin, AdminWorkspace.SUPER_ADMIN);
        AdminActivity saved = activity.save(new AdminActivity(admin.id(), admin.email(),
                "CRM_REVIEW_UPDATED", "CRM_REVIEW", id, "followUpStatus=" + request.status()));
        return ApiResponse.ok(saved);
    }

    @GetMapping("/crm/follow-ups")
    public ApiResponse<List<AdminActivity>> crmFollowUps(@AuthenticationPrincipal AdminPrincipal admin) {
        access.require(admin, AdminWorkspace.SUPER_ADMIN);
        return ApiResponse.ok(activity.findAll().stream()
                .filter(item -> "CRM_FOLLOW_UP".equals(item.getTargetType())).toList());
    }

    @PatchMapping("/crm/follow-ups/{id}")
    public ApiResponse<AdminActivity> toggleCrmFollowUp(@AuthenticationPrincipal AdminPrincipal admin,
                                                         @PathVariable String id,
                                                         @Valid @RequestBody CrmFollowUpUpdate request) {
        access.require(admin, AdminWorkspace.SUPER_ADMIN);
        AdminActivity saved = activity.save(new AdminActivity(admin.id(), admin.email(),
                "CRM_FOLLOW_UP_UPDATED", "CRM_FOLLOW_UP", id, "status=" + request.status()));
        return ApiResponse.ok(saved);
    }
}

