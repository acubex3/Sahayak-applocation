package com.sahayak.booking.service;

import com.sahayak.booking.domain.GooglePlayPurchase;
import com.sahayak.booking.domain.PaymentOrder;
import com.sahayak.booking.repository.GooglePlayPurchaseRepository;
import com.sahayak.booking.security.AuthUser;
import com.sahayak.booking.web.dto.PaymentDtos.GooglePlayVerifyRequest;
import com.sahayak.common.error.ApiException;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Clock;
import java.util.UUID;

@Service
public class GooglePlayPurchaseGrantService {

    public record GrantResult(UUID purchaseId, boolean newlyGranted) {
    }

    private final GooglePlayPurchaseRepository purchases;
    private final PartnerAccessService partnerAccess;
    private final UserAccessService userAccess;
    private final SubscriptionPlanService subscriptionPlans;
    private final LiveWorkSubscriptionPlanService liveWorkPlans;
    private final Clock clock;

    public GooglePlayPurchaseGrantService(
            GooglePlayPurchaseRepository purchases,
            PartnerAccessService partnerAccess,
            UserAccessService userAccess,
            SubscriptionPlanService subscriptionPlans,
            LiveWorkSubscriptionPlanService liveWorkPlans,
            Clock clock) {
        this.purchases = purchases;
        this.partnerAccess = partnerAccess;
        this.userAccess = userAccess;
        this.subscriptionPlans = subscriptionPlans;
        this.liveWorkPlans = liveWorkPlans;
        this.clock = clock;
    }

    @Transactional
    public GrantResult grant(AuthUser user, GooglePlayVerifyRequest request, String productId,
                             String purchaseTokenHash, String orderId, boolean alreadyConsumed) {
        var existing = purchases.findByPurchaseTokenHash(purchaseTokenHash);
        if (existing.isPresent()) {
            GooglePlayPurchase purchase = existing.get();
            if (!purchase.getUserId().equals(user.id())
                    || !purchase.getPurpose().equals(request.purpose())
                    || !purchase.getReferenceId().equals(request.referenceId())
                    || !purchase.getProductId().equals(productId)) {
                throw ApiException.conflict("This Google Play purchase is already linked to another account");
            }
            return new GrantResult(purchase.getId(), false);
        }
        if (alreadyConsumed) {
            throw ApiException.badRequest("This Google Play purchase has already been used");
        }

        PaymentOrder.Purpose purpose = PaymentOrder.Purpose.valueOf(request.purpose());
        UUID purchaseId = UUID.randomUUID();
        switch (purpose) {
            case SUBSCRIPTION -> partnerAccess.grantPaidSubscription(
                    user.id(), request.referenceId(), purchaseId,
                    subscriptionPlans.durationDays(request.referenceId()));
            case LIVE_WORK_POST_SUBSCRIPTION -> userAccess.grantPaidLiveWorkSubscription(
                    user.id(), UserAccessService.LIVE_WORK_POST, request.referenceId(), purchaseId,
                    liveWorkPlans.durationDays(request.referenceId()));
            case LIVE_WORK_ACCEPT_SUBSCRIPTION -> userAccess.grantPaidLiveWorkSubscription(
                    user.id(), UserAccessService.LIVE_WORK_ACCEPT, request.referenceId(), purchaseId,
                    liveWorkPlans.durationDays(request.referenceId()));
            default -> throw ApiException.badRequest("This Google Play product is not supported");
        }
        purchases.save(new GooglePlayPurchase(
                purchaseId, user.id(), purpose.name(), request.referenceId(), productId,
                purchaseTokenHash, orderId, clock.instant()));
        return new GrantResult(purchaseId, true);
    }
}
