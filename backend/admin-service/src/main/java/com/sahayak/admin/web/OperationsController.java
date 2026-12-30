package com.sahayak.admin.web;

import com.fasterxml.jackson.databind.JsonNode;
import com.sahayak.admin.client.BookingOpsClient;
import com.sahayak.admin.domain.AdminActivity;
import com.sahayak.admin.domain.AdminWorkspace;
import com.sahayak.admin.repository.AdminActivityRepository;
import com.sahayak.admin.security.AdminJwtService.AdminPrincipal;
import com.sahayak.admin.service.AdminAccess;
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
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.time.Instant;
import java.util.HashMap;
import java.util.Map;
import java.util.UUID;

/**
 * Booking and support operations for the portal. Authorisation happens here; the data itself
 * lives in booking-service and is reached through the internal admin API.
 */
@RestController
@RequestMapping("/api/v1/admin")
@RequiredArgsConstructor
public class OperationsController {

    public record InterventionBody(@NotBlank @Size(max = 64) String type,
                                   @Size(max = 1000) String note) {
    }

    public record RescheduleBody(@NotNull Instant scheduledAt) {
    }
    public record GrantAccessBody(@NotNull Instant expiresAt, @Size(max = 500) String reason) {}
    public record PlanBody(@NotNull @Min(1) @Max(50000) Integer price, boolean enabled,
                           @Size(max = 1000) String description) {}
    public record LiveWorkPlanBody(@NotNull @Min(1) @Max(50000) Integer price, boolean enabled) {}

    public record CancelBody(@Size(max = 1000) String note) {
    }

    public record CreateTicketBody(
            @NotBlank @Size(max = 80) String category,
            @NotBlank @Size(max = 160) String subject,
            @NotBlank @Size(max = 1000) String description,
            @NotBlank String requesterType,
            @NotBlank @Size(max = 120) String requesterName,
            String priority,
            UUID bookingId) {
    }

    public record MessageBody(@NotBlank @Size(max = 2000) String body, boolean internal) {
    }

    public record AssignBody(@Size(max = 120) String staffName) {
    }

    public record StatusBody(String status, String priority) {
    }

    private static final AdminWorkspace[] BOOKING_WORKSPACES = {
            AdminWorkspace.SUPER_ADMIN, AdminWorkspace.BOOKING_MANAGER, AdminWorkspace.OPERATIONS_MANAGER};
    private static final AdminWorkspace[] TICKET_WORKSPACES = {
            AdminWorkspace.SUPER_ADMIN, AdminWorkspace.HELP_SUPPORT};

    private static final String TARGET_BOOKING = "BOOKING";
    private static final String TARGET_TICKET = "TICKET";

    private final BookingOpsClient ops;
    private final AdminAccess access;
    private final AdminActivityRepository activity;

    @GetMapping("/invoice-template")
    public ApiResponse<JsonNode> invoiceTemplate(@AuthenticationPrincipal AdminPrincipal admin) {
        access.require(admin, AdminWorkspace.SUPER_ADMIN);
        return ApiResponse.ok(ops.get("/invoice-template"));
    }

    @org.springframework.web.bind.annotation.PutMapping("/invoice-template")
    public ApiResponse<JsonNode> updateInvoiceTemplate(@AuthenticationPrincipal AdminPrincipal admin,
                                                       @RequestBody java.util.Map<String, String> body) {
        access.require(admin, AdminWorkspace.SUPER_ADMIN);
        JsonNode result = ops.put("/invoice-template", body);
        record(admin, "INVOICE_TEMPLATE_UPDATED", "INVOICE_TEMPLATE", "default", "fields=" + body.keySet());
        return ApiResponse.ok(result);
    }

    @GetMapping("/subscription-plans")
    public ApiResponse<JsonNode> plans(@AuthenticationPrincipal AdminPrincipal admin) {
        access.require(admin, AdminWorkspace.SUPER_ADMIN);
        return ApiResponse.ok(ops.get("/subscription-plans"));
    }

    @GetMapping("/payments")
    public ApiResponse<JsonNode> payments(@AuthenticationPrincipal AdminPrincipal admin) {
        access.require(admin, AdminWorkspace.SUPER_ADMIN);
        return ApiResponse.ok(ops.get("/payments"));
    }

    @PostMapping("/subscription-plans/publish")
    public ApiResponse<JsonNode> publishPlans(@AuthenticationPrincipal AdminPrincipal admin) {
        access.require(admin, AdminWorkspace.SUPER_ADMIN);
        JsonNode result = ops.post("/subscription-plans/publish", Map.of());
        record(admin, "SUBSCRIPTION_PLANS_PUBLISHED", "SUBSCRIPTION_PLAN", "paid", "Prices published");
        return ApiResponse.ok(result);
    }

    @PostMapping("/subscription-plans/{type}")
    public ApiResponse<JsonNode> configurePlan(@AuthenticationPrincipal AdminPrincipal admin,
                                               @PathVariable String type, @Valid @RequestBody PlanBody body) {
        access.require(admin, AdminWorkspace.SUPER_ADMIN);
        JsonNode result = ops.post("/subscription-plans/" + type,
                Map.of("price", body.price(), "enabled", body.enabled(),
                        "description", body.description() == null ? "" : body.description()));
        record(admin, "SUBSCRIPTION_PLAN_CONFIGURED", "SUBSCRIPTION_PLAN", type,
                "price=" + body.price() + ", enabled=" + body.enabled());
        return ApiResponse.ok(result);
    }

    @GetMapping("/access-policy")
    public ApiResponse<JsonNode> accessPolicy(@AuthenticationPrincipal AdminPrincipal admin) {
        access.require(admin, AdminWorkspace.SUPER_ADMIN);
        return ApiResponse.ok(ops.get("/access-policy"));
    }

    @org.springframework.web.bind.annotation.PutMapping("/access-policy")
    public ApiResponse<JsonNode> updateAccessPolicy(@AuthenticationPrincipal AdminPrincipal admin,
                                                    @RequestBody Map<String, Object> body) {
        access.require(admin, AdminWorkspace.SUPER_ADMIN);
        JsonNode result = ops.put("/access-policy", body);
        record(admin, "ACCESS_POLICY_UPDATED", "ACCESS_POLICY", "default", body.toString());
        return ApiResponse.ok(result);
    }

    @GetMapping("/live-work-subscription-plans")
    public ApiResponse<JsonNode> liveWorkPlans(@AuthenticationPrincipal AdminPrincipal admin,
                                               @RequestParam String scope) {
        access.require(admin, AdminWorkspace.SUPER_ADMIN);
        return ApiResponse.ok(ops.get("/live-work-subscription-plans?scope=" + scope));
    }

    @PostMapping("/live-work-subscription-plans/{scope}/{type}")
    public ApiResponse<JsonNode> configureLiveWorkPlan(@AuthenticationPrincipal AdminPrincipal admin,
                                                       @PathVariable String scope, @PathVariable String type,
                                                       @Valid @RequestBody LiveWorkPlanBody body) {
        access.require(admin, AdminWorkspace.SUPER_ADMIN);
        JsonNode result = ops.post("/live-work-subscription-plans/" + scope + "/" + type,
                Map.of("price", body.price(), "enabled", body.enabled()));
        record(admin, "LIVE_WORK_PLAN_CONFIGURED", "LIVE_WORK_PLAN", scope + ":" + type,
                "price=" + body.price() + ", enabled=" + body.enabled());
        return ApiResponse.ok(result);
    }

    @PostMapping("/live-work-subscription-plans/{scope}/publish")
    public ApiResponse<JsonNode> publishLiveWorkPlans(@AuthenticationPrincipal AdminPrincipal admin,
                                                      @PathVariable String scope) {
        access.require(admin, AdminWorkspace.SUPER_ADMIN);
        JsonNode result = ops.post("/live-work-subscription-plans/" + scope + "/publish", Map.of());
        record(admin, "LIVE_WORK_PLANS_PUBLISHED", "LIVE_WORK_PLAN", scope, "Prices published");
        return ApiResponse.ok(result);
    }

    @GetMapping("/partners/{id}/access")
    public ApiResponse<JsonNode> access(@AuthenticationPrincipal AdminPrincipal admin, @PathVariable UUID id) {
        access.require(admin, AdminWorkspace.SUPER_ADMIN);
        return ApiResponse.ok(ops.get("/partners/" + id + "/access"));
    }

    @PostMapping("/partners/{id}/access")
    public ApiResponse<JsonNode> grantAccess(@AuthenticationPrincipal AdminPrincipal admin, @PathVariable UUID id,
                                             @Valid @RequestBody GrantAccessBody body) {
        access.require(admin, AdminWorkspace.SUPER_ADMIN);
        JsonNode result = ops.post("/partners/" + id + "/access", Map.of(
                "expiresAt", body.expiresAt().toString(),
                "reason", body.reason() == null ? "" : body.reason(),
                "performedBy", admin.email()));
        record(admin, "PARTNER_ACCESS_GRANTED", "PARTNER", id, body.reason());
        return ApiResponse.ok(result);
    }

    @PostMapping("/partners/{id}/access/{grantId}/revoke")
    public ApiResponse<JsonNode> revokeAccess(@AuthenticationPrincipal AdminPrincipal admin, @PathVariable UUID id,
                                              @PathVariable UUID grantId) {
        access.require(admin, AdminWorkspace.SUPER_ADMIN);
        JsonNode result = ops.post("/partners/" + id + "/access/" + grantId + "/revoke",
                Map.of("performedBy", admin.email()));
        record(admin, "PARTNER_ACCESS_REVOKED", "PARTNER", id, grantId.toString());
        return ApiResponse.ok(result);
    }

    @GetMapping("/bookings")
    public ApiResponse<JsonNode> bookings(@AuthenticationPrincipal AdminPrincipal admin) {
        access.require(admin, BOOKING_WORKSPACES);
        return ApiResponse.ok(ops.get("/bookings"));
    }

    @GetMapping("/bookings/{id}")
    public ApiResponse<JsonNode> booking(@AuthenticationPrincipal AdminPrincipal admin, @PathVariable UUID id) {
        access.require(admin, BOOKING_WORKSPACES);
        return ApiResponse.ok(ops.get("/bookings/" + id));
    }

    @PostMapping("/bookings/{id}/interventions")
    public ApiResponse<JsonNode> intervene(@AuthenticationPrincipal AdminPrincipal admin,
                                           @PathVariable UUID id,
                                           @Valid @RequestBody InterventionBody body) {
        access.require(admin, BOOKING_WORKSPACES);
        JsonNode result = ops.post("/bookings/" + id + "/interventions", Map.of(
                "type", body.type(),
                "note", body.note() == null ? "" : body.note(),
                "performedBy", admin.email()));
        record(admin, "BOOKING_INTERVENTION", TARGET_BOOKING, id, body.type());
        return ApiResponse.ok(result, "Intervention recorded");
    }

    @PostMapping("/bookings/{id}/reschedule")
    public ApiResponse<JsonNode> reschedule(@AuthenticationPrincipal AdminPrincipal admin,
                                            @PathVariable UUID id,
                                            @Valid @RequestBody RescheduleBody body) {
        access.require(admin, BOOKING_WORKSPACES);
        JsonNode result = ops.post("/bookings/" + id + "/reschedule", Map.of(
                "scheduledAt", body.scheduledAt().toString(),
                "performedBy", admin.email()));
        record(admin, "BOOKING_RESCHEDULED", TARGET_BOOKING, id, body.scheduledAt().toString());
        return ApiResponse.ok(result, "Booking rescheduled");
    }

    @PostMapping("/bookings/{id}/cancel")
    public ApiResponse<JsonNode> cancel(@AuthenticationPrincipal AdminPrincipal admin,
                                        @PathVariable UUID id,
                                        @Valid @RequestBody CancelBody body) {
        access.require(admin, BOOKING_WORKSPACES);
        JsonNode result = ops.post("/bookings/" + id + "/cancel", Map.of(
                "note", body.note() == null ? "" : body.note(),
                "performedBy", admin.email()));
        record(admin, "BOOKING_CANCELLED", TARGET_BOOKING, id, body.note());
        return ApiResponse.ok(result, "Booking cancelled");
    }

    @GetMapping("/tickets")
    public ApiResponse<JsonNode> tickets(@AuthenticationPrincipal AdminPrincipal admin) {
        access.require(admin, TICKET_WORKSPACES);
        return ApiResponse.ok(ops.get("/tickets"));
    }

    @GetMapping("/tickets/{id}")
    public ApiResponse<JsonNode> ticket(@AuthenticationPrincipal AdminPrincipal admin, @PathVariable UUID id) {
        access.require(admin, TICKET_WORKSPACES);
        return ApiResponse.ok(ops.get("/tickets/" + id));
    }

    @PostMapping("/tickets")
    public ApiResponse<JsonNode> createTicket(@AuthenticationPrincipal AdminPrincipal admin,
                                              @Valid @RequestBody CreateTicketBody body) {
        access.require(admin, TICKET_WORKSPACES);
        Map<String, Object> payload = new HashMap<>();
        payload.put("category", body.category());
        payload.put("subject", body.subject());
        payload.put("description", body.description());
        payload.put("requesterType", body.requesterType());
        payload.put("requesterName", body.requesterName());
        payload.put("performedBy", admin.email());
        if (body.priority() != null) payload.put("priority", body.priority());
        if (body.bookingId() != null) payload.put("bookingId", body.bookingId().toString());
        JsonNode result = ops.post("/tickets", payload);
        record(admin, "TICKET_CREATED", TARGET_TICKET, ticketId(result), body.subject());
        return ApiResponse.ok(result, "Ticket created");
    }

    @PostMapping("/tickets/{id}/messages")
    public ApiResponse<JsonNode> message(@AuthenticationPrincipal AdminPrincipal admin,
                                         @PathVariable UUID id,
                                         @Valid @RequestBody MessageBody body) {
        access.require(admin, TICKET_WORKSPACES);
        JsonNode result = ops.post("/tickets/" + id + "/messages", Map.of(
                "body", body.body(),
                "internal", body.internal(),
                "senderName", admin.email()));
        record(admin, body.internal() ? "TICKET_INTERNAL_NOTE" : "TICKET_REPLY", TARGET_TICKET, id,
                truncate(body.body(), 200));
        return ApiResponse.ok(result, "Message sent");
    }

    @PostMapping("/tickets/{id}/assign")
    public ApiResponse<JsonNode> assign(@AuthenticationPrincipal AdminPrincipal admin,
                                        @PathVariable UUID id,
                                        @Valid @RequestBody AssignBody body) {
        access.require(admin, TICKET_WORKSPACES);
        JsonNode result = ops.post("/tickets/" + id + "/assign", Map.of(
                "staffName", body.staffName() == null ? "" : body.staffName(),
                "performedBy", admin.email()));
        record(admin, "TICKET_ASSIGNED", TARGET_TICKET, id, body.staffName());
        return ApiResponse.ok(result, "Ticket assigned");
    }

    @PostMapping("/tickets/{id}/status")
    public ApiResponse<JsonNode> status(@AuthenticationPrincipal AdminPrincipal admin,
                                        @PathVariable UUID id,
                                        @Valid @RequestBody StatusBody body) {
        access.require(admin, TICKET_WORKSPACES);
        Map<String, Object> payload = new HashMap<>();
        payload.put("performedBy", admin.email());
        if (body.status() != null) payload.put("status", body.status());
        if (body.priority() != null) payload.put("priority", body.priority());
        JsonNode result = ops.post("/tickets/" + id + "/status", payload);
        record(admin, "TICKET_UPDATED", TARGET_TICKET, id,
                "status=" + body.status() + ", priority=" + body.priority());
        return ApiResponse.ok(result, "Ticket updated");
    }

    private void record(AdminPrincipal admin, String action, String targetType, UUID targetId, String details) {
        record(admin, action, targetType, targetId == null ? "" : targetId.toString(), details);
    }

    private void record(AdminPrincipal admin, String action, String targetType, String targetId, String details) {
        activity.save(new AdminActivity(admin.id(), admin.email(), action, targetType,
                targetId == null ? "" : targetId, details));
    }

    private static UUID ticketId(JsonNode result) {
        String id = result.path("ticket").path("id").asText("");
        return id.isBlank() ? null : UUID.fromString(id);
    }

    private static String truncate(String value, int max) {
        return value.length() <= max ? value : value.substring(0, max);
    }
}
