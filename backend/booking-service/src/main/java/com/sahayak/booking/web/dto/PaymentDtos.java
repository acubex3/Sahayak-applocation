package com.sahayak.booking.web.dto;

import com.sahayak.booking.domain.PaymentOrder;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;

import java.time.Instant;
import java.util.UUID;

public final class PaymentDtos {
    private PaymentDtos() {
    }

    public record CreateOrderRequest(
            @NotBlank @Pattern(regexp = "BOOKING|COMMISSION_SETTLEMENT|SUBSCRIPTION|LIVE_WORK_POST_SUBSCRIPTION|LIVE_WORK_ACCEPT_SUBSCRIPTION") String purpose,
            @Size(max = 64) String referenceId) {
    }

    public record VerifyRequest(@NotBlank @Size(max = 128) String orderId,
                                @NotBlank @Size(max = 128) String paymentId,
                                @NotBlank @Pattern(regexp = "[0-9a-fA-F]{64}") String signature) {
    }

    public record GooglePlayVerifyRequest(
            @NotBlank @Pattern(regexp = "SUBSCRIPTION|LIVE_WORK_POST_SUBSCRIPTION|LIVE_WORK_ACCEPT_SUBSCRIPTION")
            String purpose,
            @NotBlank @Pattern(regexp = "WEEKLY|MONTHLY|SINGLE") String referenceId,
            @NotBlank @Size(max = 128) String productId,
            @NotBlank @Size(max = 4096) String purchaseToken) {
    }

    public record GooglePlayPurchaseDto(UUID purchaseId, String status, boolean consumptionPending) {
    }

    public record PaymentDto(UUID id, String orderId, String paymentId, String purpose,
                             int amountInr, String currency, String status, Instant createdAt,
                             Instant paidAt, String referenceId, String failureReason,
                             String publicKeyId, String refundId, String refundStatus) {
        public static PaymentDto from(PaymentOrder order) {
            return from(order, null);
        }
        public static PaymentDto from(PaymentOrder order, String publicKeyId) {
            return new PaymentDto(order.getId(), order.getGatewayOrderId(), order.getGatewayPaymentId(),
                    order.getPurpose().name(), order.getAmountInr(), "INR", order.getStatus().name(),
                    order.getCreatedAt(), order.getPaidAt(), order.getReferenceId(),
                    order.getFailureReason(), publicKeyId,
                    order.getGatewayRefundId(), order.getRefundStatus());
        }
    }

    public record AdminPaymentDto(UUID id, UUID userId, String orderId, String paymentId, String purpose,
                                  int amountInr, String gateway, String status, Instant createdAt,
                                  Instant paidAt, String referenceId, String failureReason,
                                  String refundId, String refundStatus) {
        public static AdminPaymentDto from(PaymentOrder order) {
            return new AdminPaymentDto(order.getId(), order.getUserId(), order.getGatewayOrderId(),
                    order.getGatewayPaymentId(), order.getPurpose().name(), order.getAmountInr(),
                    order.getGateway(), order.getStatus().name(), order.getCreatedAt(), order.getPaidAt(),
                    order.getReferenceId(), order.getFailureReason(), order.getGatewayRefundId(),
                    order.getRefundStatus());
        }
    }
}
