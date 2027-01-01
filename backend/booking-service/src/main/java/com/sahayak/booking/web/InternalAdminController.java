package com.sahayak.booking.web;

import com.sahayak.booking.service.AdminOpsService;
import com.sahayak.booking.service.AdminOpsService.CustomerSummary;
import com.sahayak.booking.service.AccessPolicyService;
import com.sahayak.booking.service.LiveWorkSubscriptionPlanService;
import com.sahayak.booking.service.PaymentService;
import com.sahayak.booking.service.PartnerAccessService;
import com.sahayak.booking.service.PartnerAccessService.GrantDto;
import com.sahayak.booking.service.SubscriptionPlanService;
import com.sahayak.booking.service.SubscriptionPlanService.PlanDto;
import com.sahayak.booking.web.dto.AdminOpsDtos.AssignRequest;
import com.sahayak.booking.web.dto.AdminOpsDtos.BookingDetailDto;
import com.sahayak.booking.web.dto.AdminOpsDtos.CancelRequest;
import com.sahayak.booking.web.dto.AdminOpsDtos.CreateTicketRequest;
import com.sahayak.booking.web.dto.AdminOpsDtos.InterventionRequest;
import com.sahayak.booking.web.dto.AdminOpsDtos.MessageRequest;
import com.sahayak.booking.web.dto.AdminOpsDtos.RescheduleRequest;
import com.sahayak.booking.web.dto.AdminOpsDtos.StatusRequest;
import com.sahayak.booking.web.dto.AdminOpsDtos.TicketDetailDto;
import com.sahayak.booking.web.dto.AdminOpsDtos.TicketDto;
import com.sahayak.booking.web.dto.BookingDtos.BookingDto;
import com.sahayak.booking.web.dto.PaymentDtos.AdminPaymentDto;
import com.sahayak.common.api.ApiResponse;
import com.sahayak.common.error.ApiException;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.Max;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestHeader;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.util.List;
import java.util.UUID;
import java.time.Instant;

/**
 * Operations API called only by admin-service. Not routed by the gateway; guarded by the X-Internal-Token header.
 */
@RestController
@RequestMapping("/internal/v1/admin")
public class InternalAdminController {

    private static final String HEADER = "X-Internal-Token";

    private final AdminOpsService ops;
    private final String internalToken;
    private final PartnerAccessService access;
    private final SubscriptionPlanService plans;
    private final AccessPolicyService accessPolicy;
    private final LiveWorkSubscriptionPlanService liveWorkPlans;
    private final PaymentService payments;
    @org.springframework.beans.factory.annotation.Autowired
    private com.sahayak.booking.service.InvoiceService invoices;

    public InternalAdminController(AdminOpsService ops, @Value("${sahayak.internal.token}") String internalToken,
                                   PartnerAccessService access, SubscriptionPlanService plans,
                                   AccessPolicyService accessPolicy,
                                   LiveWorkSubscriptionPlanService liveWorkPlans,
                                   PaymentService payments) {
        this.ops = ops;
        this.internalToken = internalToken;
        this.access = access;
        this.plans = plans;
        this.accessPolicy = accessPolicy;
        this.liveWorkPlans = liveWorkPlans;
        this.payments = payments;
    }

    public record GrantRequest(@NotNull Instant expiresAt, @Size(max = 500) String reason,
                               @NotBlank @Size(max = 255) String performedBy) {}
    public record RevokeGrantRequest(@NotBlank @Size(max = 255) String performedBy) {}
    public record PlanRequest(@NotNull @Min(1) @Max(50000) Integer price, boolean enabled) {}
    public record TierRequest(@NotBlank @Size(max = 32) String type,
                              @NotBlank @Size(max = 80) String label,
                              @NotNull @Min(1) @Max(50000) Integer price,
                              @NotNull @Min(1) @Max(36500) Integer durationDays,
                              boolean enabled, @Size(max = 200000) String description) {}
    public record TierUpdateRequest(@NotNull @Min(1) @Max(50000) Integer price, boolean enabled,
                                    @Size(max = 80) String label,
                                    @Min(1) @Max(36500) Integer durationDays,
                                    @Size(max = 200000) String description) {}
    public record LiveWorkPlanRequest(@NotNull @Min(1) @Max(50000) Integer price, boolean enabled) {}

    @GetMapping("/access-policy")
    public ApiResponse<AccessPolicyService.PolicyDto> accessPolicy(
            @RequestHeader(value = HEADER, required = false) String token) {
        requireInternalToken(token);
        return ApiResponse.ok(accessPolicy.current());
    }

    @org.springframework.web.bind.annotation.PutMapping("/access-policy")
    public ApiResponse<AccessPolicyService.PolicyDto> updateAccessPolicy(
            @RequestHeader(value = HEADER, required = false) String token,
            @Valid @RequestBody AccessPolicyService.PolicyUpdate body) {
        requireInternalToken(token);
        return ApiResponse.ok(accessPolicy.configure(body));
    }

    @GetMapping("/live-work-subscription-plans")
    public ApiResponse<List<LiveWorkSubscriptionPlanService.PlanDto>> liveWorkPlans(
            @RequestHeader(value = HEADER, required = false) String token,
            @RequestParam String scope) {
        requireInternalToken(token);
        return ApiResponse.ok(liveWorkPlans.list(scope));
    }

    @PostMapping("/live-work-subscription-plans/{scope}/{type}")
    public ApiResponse<LiveWorkSubscriptionPlanService.PlanDto> configureLiveWorkPlan(
            @RequestHeader(value = HEADER, required = false) String token,
            @PathVariable String scope, @PathVariable String type,
            @Valid @RequestBody LiveWorkPlanRequest body) {
        requireInternalToken(token);
        return ApiResponse.ok(liveWorkPlans.configure(scope, type, body.price(), body.enabled()));
    }

    @PostMapping("/live-work-subscription-plans/{scope}/publish")
    public ApiResponse<List<LiveWorkSubscriptionPlanService.PublishedPlanDto>> publishLiveWorkPlans(
            @RequestHeader(value = HEADER, required = false) String token,
            @PathVariable String scope) {
        requireInternalToken(token);
        return ApiResponse.ok(liveWorkPlans.publish(scope));
    }

    @GetMapping("/invoice-template")
    public ApiResponse<java.util.Map<String, String>> invoiceTemplate(
            @RequestHeader(value = HEADER, required = false) String token) {
        requireInternalToken(token);
        return ApiResponse.ok(invoices.template());
    }

    @org.springframework.web.bind.annotation.PutMapping("/invoice-template")
    public ApiResponse<java.util.Map<String, String>> updateInvoiceTemplate(
            @RequestHeader(value = HEADER, required = false) String token,
            @RequestBody java.util.Map<String, String> body) {
        requireInternalToken(token);
        return ApiResponse.ok(invoices.updateTemplate(body));
    }

    @GetMapping("/subscription-plans")
    public ApiResponse<List<PlanDto>> plans(@RequestHeader(value = HEADER, required = false) String token) {
        requireInternalToken(token);
        return ApiResponse.ok(plans.list());
    }

    @GetMapping("/payments")
    public ApiResponse<List<AdminPaymentDto>> payments(
            @RequestHeader(value = HEADER, required = false) String token) {
        requireInternalToken(token);
        return ApiResponse.ok(payments.adminHistory());
    }

    @PostMapping("/payments/{orderId}/refund")
    public ApiResponse<java.util.Map<String, Object>> refundPayment(
            @RequestHeader(value = HEADER, required = false) String token,
            @PathVariable UUID orderId) {
        requireInternalToken(token);
        boolean accepted = payments.refundPaymentOrder(orderId);
        return ApiResponse.ok(java.util.Map.of("accepted", accepted, "orderId", orderId.toString()),
                "Refund request submitted");
    }

    @PostMapping("/subscription-plans/publish")
    public ApiResponse<List<SubscriptionPlanService.PublishedPlanDto>> publishPlans(
            @RequestHeader(value = HEADER, required = false) String token) {
        requireInternalToken(token);
        return ApiResponse.ok(plans.publish());
    }

    @PostMapping("/subscription-plans/{type}")
    public ApiResponse<PlanDto> configurePlan(@RequestHeader(value = HEADER, required = false) String token,
                                               @PathVariable String type,
                                               @Valid @RequestBody TierUpdateRequest body) {
        requireInternalToken(token);
        return ApiResponse.ok(plans.configure(type, body.label(), body.durationDays(),
                body.price(), body.enabled(), body.description()));
    }

    @PostMapping("/subscription-plans")
    public ApiResponse<PlanDto> createPlan(@RequestHeader(value = HEADER, required = false) String token,
                                           @Valid @RequestBody TierRequest body) {
        requireInternalToken(token);
        return ApiResponse.ok(plans.create(body.type(), body.label(), body.price(),
                body.durationDays(), body.enabled(), body.description()));
    }

    @org.springframework.web.bind.annotation.DeleteMapping("/subscription-plans/{type}")
    public ApiResponse<Void> deletePlan(@RequestHeader(value = HEADER, required = false) String token,
                                        @PathVariable String type) {
        requireInternalToken(token);
        plans.delete(type);
        return ApiResponse.ok(null, "Subscription tier unpublished");
    }

    @GetMapping("/partners/{id}/access")
    public ApiResponse<List<GrantDto>> access(@RequestHeader(value = HEADER, required = false) String token,
                                              @PathVariable UUID id) {
        requireInternalToken(token);
        return ApiResponse.ok(access.list(id));
    }

    @PostMapping("/partners/{id}/access")
    public ApiResponse<GrantDto> grant(@RequestHeader(value = HEADER, required = false) String token,
                                       @PathVariable UUID id, @Valid @RequestBody GrantRequest body) {
        requireInternalToken(token);
        return ApiResponse.ok(access.grant(id, body.expiresAt(), body.reason(), body.performedBy()));
    }

    @PostMapping("/partners/{id}/access/{grantId}/revoke")
    public ApiResponse<GrantDto> revoke(@RequestHeader(value = HEADER, required = false) String token,
                                        @PathVariable UUID id, @PathVariable UUID grantId,
                                        @Valid @RequestBody RevokeGrantRequest body) {
        requireInternalToken(token);
        return ApiResponse.ok(access.revoke(id, grantId, body.performedBy()));
    }

    @GetMapping("/bookings")
    public ApiResponse<List<BookingDto>> bookings(@RequestHeader(value = HEADER, required = false) String token) {
        requireInternalToken(token);
        return ApiResponse.ok(ops.listBookings());
    }

    @GetMapping("/customer-summaries")
    public ApiResponse<List<CustomerSummary>> customerSummaries(
            @RequestHeader(value = HEADER, required = false) String token) {
        requireInternalToken(token);
        return ApiResponse.ok(ops.customerSummaries());
    }

    @GetMapping("/bookings/{id}")
    public ApiResponse<BookingDetailDto> booking(@RequestHeader(value = HEADER, required = false) String token,
                                                 @PathVariable UUID id) {
        requireInternalToken(token);
        return ApiResponse.ok(ops.bookingDetail(id));
    }

    @PostMapping("/bookings/{id}/interventions")
    public ApiResponse<BookingDetailDto> intervene(@RequestHeader(value = HEADER, required = false) String token,
                                                   @PathVariable UUID id,
                                                   @Valid @RequestBody InterventionRequest body) {
        requireInternalToken(token);
        return ApiResponse.ok(ops.intervene(id, body.type(), body.note(), body.performedBy()));
    }

    @PostMapping("/bookings/{id}/reschedule")
    public ApiResponse<BookingDetailDto> reschedule(@RequestHeader(value = HEADER, required = false) String token,
                                                    @PathVariable UUID id,
                                                    @Valid @RequestBody RescheduleRequest body) {
        requireInternalToken(token);
        return ApiResponse.ok(ops.reschedule(id, body.scheduledAt(), body.performedBy()));
    }

    @PostMapping("/bookings/{id}/cancel")
    public ApiResponse<BookingDetailDto> cancel(@RequestHeader(value = HEADER, required = false) String token,
                                                @PathVariable UUID id,
                                                @Valid @RequestBody CancelRequest body) {
        requireInternalToken(token);
        return ApiResponse.ok(ops.cancel(id, body.note(), body.performedBy()));
    }

    @GetMapping("/tickets")
    public ApiResponse<List<TicketDto>> tickets(@RequestHeader(value = HEADER, required = false) String token) {
        requireInternalToken(token);
        return ApiResponse.ok(ops.listTickets());
    }

    @PostMapping("/tickets")
    public ApiResponse<TicketDetailDto> createTicket(@RequestHeader(value = HEADER, required = false) String token,
                                                     @Valid @RequestBody CreateTicketRequest body) {
        requireInternalToken(token);
        return ApiResponse.ok(ops.createTicket(body));
    }

    @GetMapping("/tickets/{id}")
    public ApiResponse<TicketDetailDto> ticket(@RequestHeader(value = HEADER, required = false) String token,
                                               @PathVariable UUID id) {
        requireInternalToken(token);
        return ApiResponse.ok(ops.ticketDetail(id));
    }

    @PostMapping("/tickets/{id}/messages")
    public ApiResponse<TicketDetailDto> message(@RequestHeader(value = HEADER, required = false) String token,
                                                @PathVariable UUID id,
                                                @Valid @RequestBody MessageRequest body) {
        requireInternalToken(token);
        return ApiResponse.ok(ops.addMessage(id, body.body(), body.internal(), body.senderName()));
    }

    @PostMapping("/tickets/{id}/assign")
    public ApiResponse<TicketDetailDto> assign(@RequestHeader(value = HEADER, required = false) String token,
                                               @PathVariable UUID id,
                                               @Valid @RequestBody AssignRequest body) {
        requireInternalToken(token);
        return ApiResponse.ok(ops.assign(id, body.staffName(), body.performedBy()));
    }

    @PostMapping("/tickets/{id}/status")
    public ApiResponse<TicketDetailDto> status(@RequestHeader(value = HEADER, required = false) String token,
                                               @PathVariable UUID id,
                                               @Valid @RequestBody StatusRequest body) {
        requireInternalToken(token);
        return ApiResponse.ok(ops.updateStatus(id, body.status(), body.priority(), body.performedBy()));
    }

    private void requireInternalToken(String provided) {
        if (internalToken == null || internalToken.isBlank() || provided == null
                || !MessageDigest.isEqual(
                        internalToken.getBytes(StandardCharsets.UTF_8),
                        provided.getBytes(StandardCharsets.UTF_8))) {
            throw ApiException.unauthorized("Invalid internal token");
        }
    }
}
