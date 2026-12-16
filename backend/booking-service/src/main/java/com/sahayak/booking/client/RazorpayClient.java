package com.sahayak.booking.client;

import com.sahayak.common.error.ApiException;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Component;
import org.springframework.web.client.RestClient;
import org.springframework.web.client.RestClientResponseException;
import org.springframework.web.client.ResourceAccessException;

import java.util.Map;
import java.util.Optional;

@Component
public class RazorpayClient {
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

    private int amountInPaise(int amountInr) {
        return Math.multiplyExact(amountInr, 100);
    }

    private record OrdersResponse(java.util.List<OrderResponse> items) {
    }

    private record OrderResponse(String id, String currency, int amount, String receipt) {
    }
}
