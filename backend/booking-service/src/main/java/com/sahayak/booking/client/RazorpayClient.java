package com.sahayak.booking.client;

import com.sahayak.common.error.ApiException;
import com.fasterxml.jackson.annotation.JsonProperty;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Component;
import org.springframework.web.client.RestClient;
import org.springframework.web.client.RestClientResponseException;
import org.springframework.web.client.ResourceAccessException;

import java.util.Map;
import java.util.Optional;
import java.util.Set;

@Component
public class RazorpayClient {
    public enum PaymentVerification {
        CONFIRMED,
        FAILED,
        PENDING
    }

    private final RestClient rest = RestClient.builder()
            .baseUrl("https://api.razorpay.com/v1")
            .build();

    public String createOrder(String keyId, String keySecret, int amountInr, String receipt) {
        try {
            OrderResponse response = rest.post().uri("/orders")
                    .headers(headers -> headers.setBasicAuth(keyId, keySecret))
                    .body(Map.of("amount", amountInPaise(amountInr),
                            "currency", "INR", "receipt", receipt))
                    .retrieve().body(OrderResponse.class);
            if (response == null || response.id() == null || response.id().isBlank()
                    || !"INR".equals(response.currency())
                    || response.amount() != amountInPaise(amountInr)) {
                throw new ApiException(HttpStatus.BAD_GATEWAY, "Payment provider returned an invalid order");
            }
            return response.id();
        } catch (RestClientResponseException | ResourceAccessException ex) {
            throw new ApiException(HttpStatus.BAD_GATEWAY, "Could not create a payment order");
        } catch (ArithmeticException ex) {
            throw new ApiException(HttpStatus.BAD_REQUEST, "Payment amount is out of range");
        }
    }

    public Optional<String> findOrderByReceipt(String keyId, String keySecret, int amountInr, String receipt) {
        try {
            OrdersResponse response = rest.get()
                    .uri(uriBuilder -> uriBuilder.path("/orders")
                            .queryParam("receipt", receipt)
                            .queryParam("count", 100)
                            .build())
                    .headers(headers -> headers.setBasicAuth(keyId, keySecret))
                    .retrieve().body(OrdersResponse.class);
            if (response == null || response.items() == null) {
                return Optional.empty();
            }

            var matches = response.items().stream()
                    .filter(order -> receipt.equals(order.receipt()))
                    .toList();
            if (matches.isEmpty()) {
                return Optional.empty();
            }
            if (matches.size() != 1) {
                throw new ApiException(HttpStatus.BAD_GATEWAY,
                        "Payment provider returned multiple matching orders");
            }
            OrderResponse order = matches.get(0);
            if (order.id() == null || order.id().isBlank()
                    || !"INR".equals(order.currency())
                    || order.amount() != amountInPaise(amountInr)) {
                throw new ApiException(HttpStatus.BAD_GATEWAY, "Payment provider returned an invalid order");
            }
            return Optional.of(order.id());
        } catch (RestClientResponseException | ResourceAccessException ex) {
            throw new ApiException(HttpStatus.BAD_GATEWAY, "Could not recover a payment order");
        } catch (ArithmeticException ex) {
            throw new ApiException(HttpStatus.BAD_REQUEST, "Payment amount is out of range");
        }
    }

    public PaymentVerification verifyPayment(String keyId, String keySecret, String paymentId,
                                             String expectedOrderId, int amountInr) {
        try {
            PaymentResponse payment = rest.get()
                    .uri("/payments/{paymentId}", paymentId)
                    .headers(headers -> headers.setBasicAuth(keyId, keySecret))
                    .retrieve().body(PaymentResponse.class);
            if (payment == null || payment.id() == null || payment.status() == null) {
                throw new ApiException(HttpStatus.BAD_GATEWAY,
                        "Payment provider returned an invalid payment");
            }
            if (!paymentId.equals(payment.id())
                    || !expectedOrderId.equals(payment.orderId())
                    || !"INR".equals(payment.currency())
                    || payment.amount() != amountInPaise(amountInr)) {
                return PaymentVerification.FAILED;
            }
            return switch (payment.status().toLowerCase(java.util.Locale.ROOT)) {
                case "captured" -> PaymentVerification.CONFIRMED;
                case "authorized" -> PaymentVerification.PENDING;
                case "failed", "refunded" -> PaymentVerification.FAILED;
                default -> PaymentVerification.PENDING;
            };
        } catch (RestClientResponseException | ResourceAccessException ex) {
            throw new ApiException(HttpStatus.BAD_GATEWAY,
                    "Could not confirm payment with the provider");
        } catch (ArithmeticException ex) {
            throw new ApiException(HttpStatus.BAD_REQUEST, "Payment amount is out of range");
        }
    }

    public boolean hasActivePayments(String keyId, String keySecret, String orderId, int amountInr) {
        try {
            PaymentsResponse response = rest.get()
                    .uri(uriBuilder -> uriBuilder.path("/orders/{orderId}/payments")
                            .queryParam("count", 100)
                            .build(orderId))
                    .headers(headers -> headers.setBasicAuth(keyId, keySecret))
                    .retrieve().body(PaymentsResponse.class);
            if (response == null || response.items() == null) {
                throw new ApiException(HttpStatus.BAD_GATEWAY,
                        "Payment provider returned an invalid order payment list");
            }
            for (PaymentResponse payment : response.items()) {
                if (payment == null || payment.status() == null
                        || !orderId.equals(payment.orderId())
                        || !"INR".equals(payment.currency())
                        || payment.amount() != amountInPaise(amountInr)) {
                    throw new ApiException(HttpStatus.BAD_GATEWAY,
                            "Payment provider returned invalid order payment details");
                }
                if (!Set.of("created", "failed", "refunded")
                        .contains(payment.status().toLowerCase(java.util.Locale.ROOT))) {
                    return true;
                }
            }
            return false;
        } catch (RestClientResponseException | ResourceAccessException ex) {
            throw new ApiException(HttpStatus.BAD_GATEWAY,
                    "Could not check the payment status with the provider");
        } catch (ArithmeticException ex) {
            throw new ApiException(HttpStatus.BAD_REQUEST, "Payment amount is out of range");
        }
    }

    public RefundResponse refundPayment(String keyId, String keySecret, String paymentId,
                                        int amountInr, String idempotencyKey, String receipt) {
        try {
            RefundResponse response = rest.post()
                    .uri("/payments/{paymentId}/refund", paymentId)
                    .headers(headers -> {
                        headers.setBasicAuth(keyId, keySecret);
                        headers.set("X-Refund-Idempotency", idempotencyKey);
                    })
                    .body(Map.of("amount", amountInPaise(amountInr),
                            "speed", "normal",
                            "receipt", receipt,
                            "notes", Map.of("reason", "Booking cancellation")))
                    .retrieve().body(RefundResponse.class);
            if (response == null || response.id() == null || response.id().isBlank()
                    || !paymentId.equals(response.paymentId())
                    || !"INR".equals(response.currency())
                    || response.amount() != amountInPaise(amountInr)
                    || response.status() == null
                    || !java.util.Set.of("processed", "pending", "failed")
                    .contains(response.status().toLowerCase(java.util.Locale.ROOT))) {
                throw new ApiException(HttpStatus.BAD_GATEWAY,
                        "Payment provider returned an invalid refund");
            }
            return response;
        } catch (RestClientResponseException | ResourceAccessException ex) {
            throw new ApiException(HttpStatus.BAD_GATEWAY,
                    "Could not create the booking refund");
        } catch (ArithmeticException ex) {
            throw new ApiException(HttpStatus.BAD_REQUEST, "Refund amount is out of range");
        }
    }

    private int amountInPaise(int amountInr) {
        return Math.multiplyExact(amountInr, 100);
    }

    private record OrdersResponse(java.util.List<OrderResponse> items) {
    }

    private record PaymentsResponse(java.util.List<PaymentResponse> items) {
    }

    private record OrderResponse(String id, String currency, int amount, String receipt) {
    }

    private record PaymentResponse(String id, @JsonProperty("order_id") String orderId,
                                   int amount, String currency, String status) {
    }

    public record RefundResponse(String id, @JsonProperty("payment_id") String paymentId,
                                 int amount, String currency, String status) {
    }
}
