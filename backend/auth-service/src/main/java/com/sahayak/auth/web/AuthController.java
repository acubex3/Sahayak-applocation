package com.sahayak.auth.web;

import com.sahayak.auth.service.AuthService;
import com.sahayak.auth.web.dto.AuthDtos.AuthResponse;
import com.sahayak.auth.web.dto.AuthDtos.GoogleSignInRequest;
import com.sahayak.auth.web.dto.AuthDtos.MobileCheckRequest;
import com.sahayak.auth.web.dto.AuthDtos.ResetPasswordRequest;
import com.sahayak.auth.web.dto.AuthDtos.LoginRequest;
import com.sahayak.auth.web.dto.AuthDtos.OtpSendRequest;
import com.sahayak.auth.web.dto.AuthDtos.OtpSentResponse;
import com.sahayak.auth.web.dto.AuthDtos.OtpVerifyRequest;
import com.sahayak.auth.web.dto.AuthDtos.RefreshRequest;
import com.sahayak.auth.web.dto.AuthDtos.RegisterCustomerRequest;
import com.sahayak.auth.web.dto.AuthDtos.RegisterSahayakRequest;
import com.sahayak.common.api.ApiResponse;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/v1/auth")
@RequiredArgsConstructor
public class AuthController {

    private final AuthService authService;

    @PostMapping("/customer/register")
    public ResponseEntity<ApiResponse<AuthResponse>> registerCustomer(
            @Valid @RequestBody RegisterCustomerRequest request) {
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(ApiResponse.ok(authService.registerCustomer(request), "Account created"));
    }

    @PostMapping("/sahayak/register")
    public ResponseEntity<ApiResponse<AuthResponse>> registerSahayak(
            @Valid @RequestBody RegisterSahayakRequest request) {
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(ApiResponse.ok(authService.registerSahayak(request), "Partner account created"));
    }

    @PostMapping("/login")
    public ApiResponse<AuthResponse> login(@Valid @RequestBody LoginRequest request) {
        return ApiResponse.ok(authService.login(request));
    }

    @PostMapping("/refresh")
    public ApiResponse<AuthResponse> refresh(@Valid @RequestBody RefreshRequest request) {
        return ApiResponse.ok(authService.refresh(request.refreshToken()));
    }

    @PostMapping("/google")
    public ApiResponse<AuthResponse> googleSignIn(@Valid @RequestBody GoogleSignInRequest request) {
        return ApiResponse.ok(authService.googleSignIn(request));
    }

    @PostMapping("/otp/send")
    public ApiResponse<OtpSentResponse> sendOtp(@Valid @RequestBody OtpSendRequest request) {
        return ApiResponse.ok(authService.sendLoginOtp(request.mobile()), "OTP sent");
    }

    @PostMapping("/otp/verify")
    public ApiResponse<AuthResponse> verifyOtp(@Valid @RequestBody OtpVerifyRequest request) {
        return ApiResponse.ok(authService.loginWithOtp(request.mobile(), request.code()));
    }

    @PostMapping("/register/check-mobile")
    public ApiResponse<Void> checkMobile(@Valid @RequestBody MobileCheckRequest request) {
        authService.requireMobileAvailable(request.mobile());
        return ApiResponse.ok(null);
    }

    @PostMapping("/password/reset")
    public ApiResponse<Void> resetPassword(@Valid @RequestBody ResetPasswordRequest request) {
        authService.resetPassword(request.phoneToken(), request.newPassword());
        return ApiResponse.ok(null, "Password updated. Please sign in.");
    }
}
