package com.sahayak.booking.service;

import com.sahayak.booking.client.GooglePlayBillingClient;
import com.sahayak.booking.domain.PaymentOrder;
import com.sahayak.booking.security.AuthUser;
import com.sahayak.booking.web.dto.PaymentDtos.GooglePlayPurchaseDto;
import com.sahayak.booking.web.dto.PaymentDtos.GooglePlayVerifyRequest;
import com.sahayak.common.error.ApiException;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;

import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;
import java.util.HexFormat;
import java.util.Map;

@Service
public class GooglePlayPurchaseService {

    private static final Logger log = LoggerFactory.getLogger(GooglePlayPurchaseService.class);
    private static final Map<String, String> PRODUCTS = Map.ofEntries(
            Map.entry("SUBSCRIPTION:WEEKLY", "sahayak_partner_weekly"),
            Map.entry("SUBSCRIPTION:MONTHLY", "sahayak_partner_monthly"),
            Map.entry("SUBSCRIPTION:SINGLE", "sahayak_partner_single"),
            Map.entry("LIVE_WORK_POST_SUBSCRIPTION:WEEKLY", "sahayak_live_work_post_weekly"),
            Map.entry("LIVE_WORK_POST_SUBSCRIPTION:MONTHLY", "sahayak_live_work_post_monthly"),
            Map.entry("LIVE_WORK_POST_SUBSCRIPTION:SINGLE", "sahayak_live_work_post_single"),
            Map.entry("LIVE_WORK_ACCEPT_SUBSCRIPTION:WEEKLY", "sahayak_live_work_accept_weekly"),
            Map.entry("LIVE_WORK_ACCEPT_SUBSCRIPTION:MONTHLY", "sahayak_live_work_accept_monthly"),
            Map.entry("LIVE_WORK_ACCEPT_SUBSCRIPTION:SINGLE", "sahayak_live_work_accept_single"));

    private final GooglePlayBillingClient billing;
    private final GooglePlayPurchaseGrantService grants;
    private final SubscriptionPlanService subscriptionPlans;
    private final LiveWorkSubscriptionPlanService liveWorkPlans;

    public GooglePlayPurchaseService(
            GooglePlayBillingClient billing,
            GooglePlayPurchaseGrantService grants,
            SubscriptionPlanService subscriptionPlans,
            LiveWorkSubscriptionPlanService liveWorkPlans) {
        this.billing = billing;
        this.grants = grants;
        this.subscriptionPlans = subscriptionPlans;
        this.liveWorkPlans = liveWorkPlans;
    }

    public GooglePlayPurchaseDto verify(AuthUser user, GooglePlayVerifyRequest request) {
        if (user == null) {
            throw new ApiException(HttpStatus.UNAUTHORIZED, "Please log in to continue");
        }
        PaymentOrder.Purpose purpose;
        try {
            purpose = PaymentOrder.Purpose.valueOf(request.purpose());
        } catch (IllegalArgumentException e) {
            throw ApiException.badRequest("This Google Play product is not supported");
        }
        String expectedProduct = PRODUCTS.get(purpose.name() + ":" + request.referenceId());
        if (expectedProduct == null || !expectedProduct.equals(request.productId())) {
            throw ApiException.badRequest("Google Play product does not match the selected plan");
        }
        validatePlan(user, purpose, request.referenceId());

        GooglePlayBillingClient.ProductPurchase verified =
                billing.verifyProductPurchase(expectedProduct, request.purchaseToken());
        if (verified.purchaseState() != 0) {
            throw ApiException.badRequest("Google Play has not confirmed this purchase");
        }
        String tokenHash = sha256(request.purchaseToken());
        if (verified.consumptionState() != 0 && verified.consumptionState() != 1) {
            throw ApiException.badRequest("Google Play purchase state is invalid");
        }
        GooglePlayPurchaseGrantService.GrantResult result = grants.grant(
                user, request, expectedProduct, tokenHash, verified.orderId(),
                verified.consumptionState() == 1);
        boolean consumptionPending = false;
        if (verified.consumptionState() == 0) {
            try {
                billing.consumeProductPurchase(expectedProduct, request.purchaseToken());
            } catch (ApiException error) {
                log.warn("Google Play purchase remains unconsumed: purchaseId={}",
                        result.purchaseId(), error);
                consumptionPending = true;
            }
        }
        return new GooglePlayPurchaseDto(result.purchaseId(), "PAID", consumptionPending);
    }

    private void validatePlan(AuthUser user, PaymentOrder.Purpose purpose, String planType) {
        switch (purpose) {
            case SUBSCRIPTION -> {
                if (!user.isPartner()) {
                    throw new ApiException(HttpStatus.FORBIDDEN, "Only partners can purchase this plan");
                }
                subscriptionPlans.requirePublished(planType);
            }
            case LIVE_WORK_POST_SUBSCRIPTION -> {
                requireLiveWorkRole(user);
                liveWorkPlans.requirePublished("POST", planType);
            }
            case LIVE_WORK_ACCEPT_SUBSCRIPTION -> {
                requireLiveWorkRole(user);
                liveWorkPlans.requirePublished("ACCEPT", planType);
            }
            default -> throw ApiException.badRequest("This Google Play product is not supported");
        }
    }

    private static void requireLiveWorkRole(AuthUser user) {
        if (!user.isCustomer() && !user.isPartner()) {
            throw new ApiException(HttpStatus.FORBIDDEN, "Only customers and Sahayaks can purchase this plan");
        }
    }

    private static String sha256(String value) {
        try {
            return HexFormat.of().formatHex(
                    MessageDigest.getInstance("SHA-256").digest(value.getBytes(StandardCharsets.UTF_8)));
        } catch (NoSuchAlgorithmException e) {
            throw new IllegalStateException("SHA-256 is not available", e);
        }
    }
}
