package com.sahayak.booking.web;

import com.sahayak.booking.security.AuthUser;
import com.sahayak.booking.service.PaymentService;
import com.sahayak.booking.service.LiveWorkSubscriptionPlanService;
import com.sahayak.booking.service.GooglePlayPurchaseService;
import com.sahayak.booking.service.UserAccessService;
import com.sahayak.booking.web.dto.PaymentDtos.CreateOrderRequest;
import com.sahayak.booking.web.dto.PaymentDtos.GooglePlayPurchaseDto;
import com.sahayak.booking.web.dto.PaymentDtos.GooglePlayVerifyRequest;
import com.sahayak.booking.web.dto.PaymentDtos.PaymentDto;
import com.sahayak.booking.web.dto.PaymentDtos.VerifyRequest;
import com.sahayak.common.api.ApiResponse;
import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestHeader;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;

@RestController
@RequestMapping("/api/v1/payments")
public class PaymentController {
    private final PaymentService payments;
    private final LiveWorkSubscriptionPlanService liveWorkPlans;
    private final UserAccessService userAccess;
    private final GooglePlayPurchaseService googlePlayPurchases;

    public PaymentController(PaymentService payments, LiveWorkSubscriptionPlanService liveWorkPlans,
                             UserAccessService userAccess, GooglePlayPurchaseService googlePlayPurchases) {
        this.payments = payments;
        this.liveWorkPlans = liveWorkPlans;
        this.userAccess = userAccess;
        this.googlePlayPurchases = googlePlayPurchases;
    }

    @PostMapping("/orders")
    @ResponseStatus(HttpStatus.CREATED)
    public ApiResponse<PaymentDto> createOrder(@AuthenticationPrincipal AuthUser user,
                                               @RequestHeader(value = "Idempotency-Key", required = false) String key,
                                               @Valid @RequestBody CreateOrderRequest request) {
        return ApiResponse.ok(payments.createOrder(user, key, request));
    }

    @PostMapping("/orders/{id}/cancel")
    public ApiResponse<PaymentDto> cancelOrder(@AuthenticationPrincipal AuthUser user,
                                               @PathVariable java.util.UUID id) {
        return ApiResponse.ok(payments.cancelOrder(user, id));
    }

    @PostMapping("/verify")
    public ApiResponse<PaymentDto> verify(@AuthenticationPrincipal AuthUser user,
                                          @Valid @RequestBody VerifyRequest request) {
        return ApiResponse.ok(payments.verify(user, request));
    }

    @PostMapping("/google-play/verify")
    public ApiResponse<GooglePlayPurchaseDto> verifyGooglePlayPurchase(
            @AuthenticationPrincipal AuthUser user,
            @Valid @RequestBody GooglePlayVerifyRequest request) {
        return ApiResponse.ok(googlePlayPurchases.verify(user, request));
    }

    @GetMapping("/history")
    public ApiResponse<List<PaymentDto>> history(@AuthenticationPrincipal AuthUser user) {
        return ApiResponse.ok(payments.history(user));
    }

    @GetMapping("/live-work-subscription-plans")
    public ApiResponse<List<LiveWorkSubscriptionPlanService.PublishedPlanDto>> liveWorkPlans(
            @RequestParam String scope) {
        return ApiResponse.ok(liveWorkPlans.published(scope));
    }

    @GetMapping("/access")
    public ApiResponse<List<UserAccessService.AccessGrantDto>> access(
            @AuthenticationPrincipal AuthUser user, @RequestParam String product) {
        return ApiResponse.ok(userAccess.list(user.id(), product));
    }

    @PostMapping("/webhook")
    public ApiResponse<Void> webhook(@RequestBody String payload,
                                     @RequestHeader(value = "X-Razorpay-Signature", required = false)
                                     String signature) {
        payments.handleWebhook(payload, signature);
        return ApiResponse.ok(null);
    }
}
