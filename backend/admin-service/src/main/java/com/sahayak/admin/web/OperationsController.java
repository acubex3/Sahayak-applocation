package com.sahayak.admin.web;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.fasterxml.jackson.databind.node.ArrayNode;
import com.fasterxml.jackson.databind.node.ObjectNode;
import com.sahayak.admin.client.AuthCustomerClient;
import com.sahayak.admin.client.BookingOpsClient;
import com.sahayak.admin.client.LiveJobsCategoryClient;
import com.sahayak.admin.domain.AdminActivity;
import com.sahayak.admin.domain.AdminWorkspace;
import com.sahayak.admin.repository.AdminActivityRepository;
import com.sahayak.admin.security.AdminJwtService.AdminPrincipal;
import com.sahayak.admin.service.AdminAccess;
import com.sahayak.common.api.ApiResponse;
import com.sahayak.common.error.ApiException;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.Max;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RequestPart;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.multipart.MultipartFile;
import org.apache.pdfbox.pdmodel.PDDocument;
import org.apache.pdfbox.text.PDFTextStripper;

import java.time.Instant;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import java.io.IOException;
import java.util.LinkedHashSet;
import java.util.Locale;
import java.util.Set;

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
                           @Size(max = 80) String label,
                           @Min(1) @Max(36500) Integer durationDays,
                           @Size(max = 200000) String description) {}
    public record TierBody(@NotBlank @Size(max = 32) String type,
                           @NotBlank @Size(max = 80) String label,
                           @NotNull @Min(1) @Max(50000) Integer price,
                           @NotNull @Min(1) @Max(36500) Integer durationDays,
                           boolean enabled, @Size(max = 200000) String description) {}
    public record LiveWorkPlanBody(@NotNull @Min(1) @Max(50000) Integer price, boolean enabled) {}
    public record CategoryImportSummary(int created, int updated, int total) {}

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
    private final AuthCustomerClient authUsers;
    private final ObjectMapper mapper;
    private final AdminAccess access;
    private final AdminActivityRepository activity;
    private final LiveJobsCategoryClient liveJobCategories;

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
        return ApiResponse.ok(enrichRows(ops.get("/payments"), "userId", "userDisplayId"));
    }

    public record CommissionRuleBody(@NotNull @Min(0) @Max(100) Integer ratePercent,
                                     @NotNull @Min(0) @Max(50000) Integer minFee,
                                     @Size(max = 1000) String reason) {}

    @GetMapping("/commission/rule")
    public ApiResponse<JsonNode> commissionRule(@AuthenticationPrincipal AdminPrincipal admin) {
        access.require(admin, AdminWorkspace.SUPER_ADMIN);
        AdminActivity latest = activity.findAll().stream()
                .filter(item -> "COMMISSION_RULE_UPDATED".equals(item.getAction()))
                .max(java.util.Comparator.comparing(AdminActivity::getCreatedAt))
                .orElse(null);
        ObjectNode row = mapper.createObjectNode();
        row.put("ratePercent", 0);
        row.put("minFee", 0);
        row.put("reason", latest == null ? "" : latest.getDetails());
        row.put("updatedAt", latest == null ? "" : latest.getCreatedAt().toString());
        row.put("updatedBy", latest == null ? "" : latest.getAdminEmail());
        return ApiResponse.ok(row);
    }

    @PostMapping("/commission/rule")
    public ApiResponse<JsonNode> updateCommissionRule(@AuthenticationPrincipal AdminPrincipal admin,
                                                       @Valid @RequestBody CommissionRuleBody body) {
        access.require(admin, AdminWorkspace.SUPER_ADMIN);
        activity.save(new AdminActivity(admin.id(), admin.email(), "COMMISSION_RULE_UPDATED",
                "COMMISSION_RULE", "default",
                "ratePercent=" + body.ratePercent() + ", minFee=" + body.minFee()
                        + ", reason=" + (body.reason() == null ? "" : body.reason())));
        return commissionRule(admin);
    }

    @GetMapping("/commission/ledger")
    public ApiResponse<JsonNode> commissionLedger(@AuthenticationPrincipal AdminPrincipal admin) {
        access.require(admin, AdminWorkspace.SUPER_ADMIN);
        JsonNode payments = enrichRows(ops.get("/payments"), "userId", "userDisplayId");
        ArrayNode ledger = mapper.createArrayNode();
        if (payments.isArray()) {
            for (JsonNode payment : payments) {
                if (!"COMMISSION_SETTLEMENT".equals(payment.path("purpose").asText())) continue;
                ObjectNode row = mapper.createObjectNode();
                row.put("id", payment.path("id").asText());
                row.put("bookingId", payment.path("referenceId").asText(""));
                row.put("sahayakId", payment.path("userId").asText(""));
                row.put("sahayakName", "Account " + payment.path("userDisplayId").asText(""));
                row.put("grossAmount", payment.path("amountInr").asLong(0));
                row.put("commissionRate", 0);
                row.put("commissionAmount", payment.path("amountInr").asLong(0));
                row.put("sahayakNet", 0);
                row.put("settlementStatus", "PAID".equals(payment.path("status").asText()) ? "Settled" : "Pending");
                row.put("date", payment.path("createdAt").asText(""));
                ledger.add(row);
            }
        }
        return ApiResponse.ok(ledger);
    }

    @GetMapping("/commission/history")
    public ApiResponse<JsonNode> commissionHistory(@AuthenticationPrincipal AdminPrincipal admin) {
        access.require(admin, AdminWorkspace.SUPER_ADMIN);
        ArrayNode history = mapper.createArrayNode();
        activity.findAll().stream()
                .filter(item -> "COMMISSION_RULE_UPDATED".equals(item.getAction()))
                .sorted(java.util.Comparator.comparing(AdminActivity::getCreatedAt).reversed())
                .forEach(item -> {
                    ObjectNode row = mapper.createObjectNode();
                    row.put("id", item.getId().toString());
                    row.put("reason", item.getDetails());
                    row.put("updatedBy", item.getAdminEmail());
                    row.put("updatedAt", item.getCreatedAt().toString());
                    row.put("ratePercent", 0);
                    row.put("minFee", 0);
                    history.add(row);
                });
        return ApiResponse.ok(history);
    }

    @GetMapping("/refunds")
    public ApiResponse<JsonNode> refunds(@AuthenticationPrincipal AdminPrincipal admin) {
        access.require(admin, AdminWorkspace.SUPER_ADMIN);
        JsonNode payments = enrichRows(ops.get("/payments"), "userId", "userDisplayId");
        ArrayNode refunds = mapper.createArrayNode();
        if (!payments.isArray()) {
            throw new ApiException(HttpStatus.BAD_GATEWAY, "Unexpected payment records from booking service");
        }
        for (JsonNode payment : payments) {
            String status = payment.path("status").asText("");
            String refundStatus = payment.path("refundStatus").asText("");
            if (!Set.of("PAID", "REFUND_PENDING", "REFUNDED", "REFUND_FAILED").contains(status)
                    && refundStatus.isBlank()) {
                continue;
            }
            ObjectNode row = mapper.createObjectNode();
            row.put("id", payment.path("id").asText());
            row.put("transactionId", payment.path("paymentId").asText(payment.path("orderId").asText()));
            row.put("bookingId", payment.path("referenceId").asText(""));
            row.put("customerName", "Account " + payment.path("userDisplayId").asText(
                    payment.path("userId").asText("Unknown")));
            row.put("customerPhone", "");
            row.put("amount", payment.path("amountInr").asLong(0));
            row.put("reason", "Administrative refund request");
            row.put("status", refundStatus.isBlank() ? "Pending Approval"
                    : "processed".equalsIgnoreCase(refundStatus) ? "Processed"
                    : "failed".equalsIgnoreCase(refundStatus) ? "Disputed" : "Approved");
            row.put("requestedAt", payment.path("createdAt").asText(""));
            refunds.add(row);
        }
        return ApiResponse.ok(refunds);
    }

    public record RefundDecisionBody(@NotBlank String decision,
                                     @Size(max = 1000) String note) {}

    @PostMapping("/refunds/{id}/decision")
    public ApiResponse<JsonNode> refundDecision(@AuthenticationPrincipal AdminPrincipal admin,
                                                @PathVariable UUID id,
                                                @Valid @RequestBody RefundDecisionBody body) {
        access.require(admin, AdminWorkspace.SUPER_ADMIN);
        if ("Approved".equalsIgnoreCase(body.decision())) {
            JsonNode result = ops.post("/payments/" + id + "/refund", Map.of());
            record(admin, "REFUND_APPROVED", "REFUND", id, body.note());
            return ApiResponse.ok(result, "Refund approved and submitted");
        }
        record(admin, "REFUND_REJECTED", "REFUND", id, body.note());
        ObjectNode rejected = mapper.createObjectNode();
        rejected.put("id", id.toString());
        rejected.put("status", "Rejected");
        return ApiResponse.ok(rejected, "Refund rejected");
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
                planPayload(body));
        record(admin, "SUBSCRIPTION_PLAN_CONFIGURED", "SUBSCRIPTION_PLAN", type,
                "price=" + body.price() + ", enabled=" + body.enabled());
        return ApiResponse.ok(result);
    }

    @PostMapping("/subscription-plans")
    public ApiResponse<JsonNode> createSubscriptionTier(@AuthenticationPrincipal AdminPrincipal admin,
                                                        @Valid @RequestBody TierBody body) {
        access.require(admin, AdminWorkspace.SUPER_ADMIN);
        JsonNode result = ops.post("/subscription-plans", Map.of(
                "type", body.type(), "label", body.label(), "price", body.price(),
                "durationDays", body.durationDays(), "enabled", body.enabled(),
                "description", body.description() == null ? "" : body.description()));
        record(admin, "SUBSCRIPTION_TIER_CREATED", "SUBSCRIPTION_PLAN", body.type(), body.label());
        return ApiResponse.ok(result, "Subscription tier created as a draft");
    }

    @org.springframework.web.bind.annotation.DeleteMapping("/subscription-plans/{type}")
    public ApiResponse<Void> deleteSubscriptionTier(@AuthenticationPrincipal AdminPrincipal admin,
                                                    @PathVariable String type) {
        access.require(admin, AdminWorkspace.SUPER_ADMIN);
        ops.delete("/subscription-plans/" + type);
        record(admin, "SUBSCRIPTION_TIER_DELETED", "SUBSCRIPTION_PLAN", type, "Tier unpublished");
        return ApiResponse.ok(null, "Subscription tier unpublished");
    }

    private static Map<String, Object> planPayload(PlanBody body) {
        Map<String, Object> payload = new java.util.HashMap<>();
        payload.put("price", body.price());
        payload.put("enabled", body.enabled());
        if (body.label() != null) payload.put("label", body.label());
        if (body.durationDays() != null) payload.put("durationDays", body.durationDays());
        if (body.description() != null) payload.put("description", body.description());
        return payload;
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

    @org.springframework.web.bind.annotation.PostMapping(
            value = "/live-job-categories/import", consumes = MediaType.MULTIPART_FORM_DATA_VALUE)
    public ApiResponse<JsonNode> importLiveJobCategories(@AuthenticationPrincipal AdminPrincipal admin,
                                                          @RequestPart("file") MultipartFile file) {
        access.require(admin, AdminWorkspace.SUPER_ADMIN);
        List<String> names = parseCategoryFile(file);
        JsonNode result = liveJobCategories.importCategories(names);
        activity.save(new AdminActivity(admin.id(), admin.email(), "LIVE_JOB_CATEGORIES_IMPORTED",
                "LIVE_JOB_CATEGORY", "", "Imported " + result.path("total").asInt() + " categories"));
        return ApiResponse.ok(result, "Job categories imported");
    }

    private static List<String> parseCategoryFile(MultipartFile file) {
        if (file == null || file.isEmpty() || file.getSize() > 5 * 1024 * 1024) {
            throw com.sahayak.common.error.ApiException.badRequest("Choose a non-empty file under 5 MB");
        }
        String filename = file.getOriginalFilename() == null ? "" : file.getOriginalFilename();
        String extension = filename.substring(filename.lastIndexOf('.') + 1).toLowerCase(Locale.ROOT);
        if (!Set.of("txt", "csv", "tsv", "pdf", "json").contains(extension)) {
            throw com.sahayak.common.error.ApiException.badRequest("Supported formats are PDF, TXT, CSV, TSV and JSON");
        }
        String text;
        try {
            if ("pdf".equals(extension)) {
                try (PDDocument document = PDDocument.load(file.getInputStream())) {
                    if (document.isEncrypted()) {
                        throw com.sahayak.common.error.ApiException.badRequest("Encrypted PDFs are not supported");
                    }
                    text = new PDFTextStripper().getText(document);
                }
            } else {
                text = new String(file.getBytes(), java.nio.charset.StandardCharsets.UTF_8);
            }
        } catch (IOException error) {
            throw com.sahayak.common.error.ApiException.badRequest("Could not read the uploaded file");
        }
        if ("json".equals(extension)) {
            try {
                JsonNode root = new com.fasterxml.jackson.databind.ObjectMapper().readTree(text);
                JsonNode items = root.isArray() ? root : root.path("categories");
                if (!items.isArray()) {
                    throw com.sahayak.common.error.ApiException.badRequest("JSON must contain a categories array");
                }
                List<String> names = new java.util.ArrayList<>();
                for (JsonNode item : items) names.add(item.isTextual() ? item.asText() : item.path("name").asText(""));
                return validateCategoryNames(names);
            } catch (com.fasterxml.jackson.core.JsonProcessingException error) {
                throw com.sahayak.common.error.ApiException.badRequest("The JSON file is invalid");
            }
        }
        Set<String> names = new LinkedHashSet<>();
        for (String line : text.split("\\R")) {
            String value = line.trim();
            if (value.isEmpty() || value.startsWith("#")) continue;
            if ("csv".equals(extension) || "tsv".equals(extension)) {
                value = value.split("csv".equals(extension) ? "," : "\\t", 2)[0].trim();
                value = value.replaceAll("^\"|\"$", "").trim();
            }
            if ("name".equalsIgnoreCase(value) || "category".equalsIgnoreCase(value)) continue;
            names.add(value);
        }
        return validateCategoryNames(new java.util.ArrayList<>(names));
    }

    private static List<String> validateCategoryNames(List<String> values) {
        LinkedHashSet<String> names = new LinkedHashSet<>();
        for (String raw : values) {
            String name = raw == null ? "" : raw.trim();
            if (name.isEmpty()) continue;
            if (name.length() > 120 || name.matches(".*[\\p{Cntrl}].*")) {
                throw com.sahayak.common.error.ApiException.badRequest(
                        "Category names must be at most 120 characters without control characters");
            }
            names.add(name);
        }
        if (names.isEmpty() || names.size() > 500) {
            throw com.sahayak.common.error.ApiException.badRequest("Import between 1 and 500 category names");
        }
        return List.copyOf(names);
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
        return ApiResponse.ok(enrichRows(ops.get("/tickets"), "requesterId", "requesterDisplayId"));
    }

    @GetMapping("/tickets/{id}")
    public ApiResponse<JsonNode> ticket(@AuthenticationPrincipal AdminPrincipal admin, @PathVariable UUID id) {
        access.require(admin, TICKET_WORKSPACES);
        return ApiResponse.ok(enrichTicketDetail(ops.get("/tickets/" + id)));
    }

    private JsonNode enrichRows(JsonNode rows, String idProperty, String displayIdProperty) {
        if (!rows.isArray()) {
            throw new ApiException(HttpStatus.BAD_GATEWAY, "Unexpected account records from booking service");
        }
        List<UUID> ids = new ArrayList<>();
        for (JsonNode row : rows) {
            UUID id = parseOptionalId(row.path(idProperty));
            if (id != null && !ids.contains(id)) {
                ids.add(id);
            }
        }
        Map<UUID, String> displayIds = authUsers.displayIds(ids);
        ArrayNode enriched = mapper.createArrayNode();
        for (JsonNode row : rows) {
            ObjectNode copy = row.deepCopy();
            UUID id = parseOptionalId(row.path(idProperty));
            String displayId = id == null ? null : displayIds.get(id);
            if (displayId != null) {
                copy.put(displayIdProperty, displayId);
            }
            enriched.add(copy);
        }
        return enriched;
    }

    private JsonNode enrichTicketDetail(JsonNode detail) {
        JsonNode ticket = detail.path("ticket");
        if (!ticket.isObject()) {
            throw new ApiException(HttpStatus.BAD_GATEWAY, "Unexpected ticket details from booking service");
        }
        UUID requesterId = parseOptionalId(ticket.path("requesterId"));
        if (requesterId == null) {
            return detail;
        }
        String displayId = authUsers.displayIds(List.of(requesterId)).get(requesterId);
        if (displayId == null) {
            return detail;
        }
        ObjectNode copy = detail.deepCopy();
        ((ObjectNode) copy.path("ticket")).put("requesterDisplayId", displayId);
        return copy;
    }

    private UUID parseOptionalId(JsonNode value) {
        if (value.isMissingNode() || value.isNull() || value.asText().isBlank()) {
            return null;
        }
        try {
            return UUID.fromString(value.asText());
        } catch (IllegalArgumentException error) {
            throw new ApiException(HttpStatus.BAD_GATEWAY, "Invalid account ID from booking service");
        }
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
