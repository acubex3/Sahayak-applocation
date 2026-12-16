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
            @NotBlank @Pattern(regexp = "BOOKING|COMMISSION_SETTLEMENT|SUBSCRIPTION") String purpose,
            @Size(max = 64) String referenceId) {
    }

    public record VerifyRequest(@NotBlank @Size(max = 128) String orderId,
                                @NotBlank @Size(max = 128) String paymentId,
                                @NotBlank @Pattern(regexp = "[0-9a-fA-F]{64}") String signature) {
    }

    public record PaymentDto(UUID id, String orderId, String paymentId, String purpose,
                             int amountInr, String currency, String status, Instant createdAt,
                             Instant paidAt, String referenceId) {
        public static PaymentDto from(PaymentOrder order) {
            return new PaymentDto(order.getId(), order.getGatewayOrderId(), order.getGatewayPaymentId(),
                    order.getPurpose().name(), order.getAmountInr(), "INR", order.getStatus().name(),
                    order.getCreatedAt(), order.getPaidAt(), order.getReferenceId());
        }
    }
}
