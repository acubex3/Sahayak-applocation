package com.sahayak.booking.web;

import com.sahayak.booking.security.AuthUser;
import com.sahayak.booking.service.PaymentService;
import com.sahayak.booking.web.dto.PaymentDtos.CreateOrderRequest;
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
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;

@RestController
@RequestMapping("/api/v1/payments")
public class PaymentController {
    private final PaymentService payments;

    public PaymentController(PaymentService payments) {
        this.payments = payments;
    }

    @PostMapping("/orders")
    @ResponseStatus(HttpStatus.CREATED)
    public ApiResponse<PaymentDto> createOrder(@AuthenticationPrincipal AuthUser user,
                                               @RequestHeader(value = "Idempotency-Key", required = false) String key,
                                               @Valid @RequestBody CreateOrderRequest request) {
        return ApiResponse.ok(payments.createOrder(user, key, request));
    }

    @PostMapping("/verify")
    public ApiResponse<PaymentDto> verify(@AuthenticationPrincipal AuthUser user,
                                          @Valid @RequestBody VerifyRequest request) {
        return ApiResponse.ok(payments.verify(user, request));
    }

    @GetMapping("/history")
    public ApiResponse<List<PaymentDto>> history(@AuthenticationPrincipal AuthUser user) {
        return ApiResponse.ok(payments.history(user));
    }
}
