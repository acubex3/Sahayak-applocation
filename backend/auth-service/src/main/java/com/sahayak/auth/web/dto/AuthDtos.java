package com.sahayak.auth.web.dto;

import com.sahayak.auth.domain.UserRole;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;

import java.time.Instant;

/** Request and response payloads for the auth and profile endpoints. */
public final class AuthDtos {

    private AuthDtos() {
    }

    public record RegisterCustomerRequest(
            @NotBlank(message = "Name is required") String name,
            @NotBlank(message = "Mobile number is required") String mobile,
            @NotBlank(message = "Email is required") String email,
            @NotBlank(message = "Password is required") String password,
            String address,
            Double latitude,
            Double longitude) {
    }

    public record RegisterSahayakRequest(
            @NotBlank(message = "Name is required") String name,
            @NotBlank(message = "Mobile number is required") String mobile,
            @NotBlank(message = "Email is required") String email,
            @NotBlank(message = "Password is required") String password,
            @NotBlank(message = "Please choose the service category you offer") String categoryId,
            String shopName,
            String address,
            @NotNull(message = "Latitude is required") Double latitude,
            @NotNull(message = "Longitude is required") Double longitude,
            String idProofUrl,
            boolean termsAccepted) {
    }

    public record LoginRequest(
            @NotBlank(message = "Email is required") String email,
            @NotBlank(message = "Password is required") String password,
            @NotNull(message = "Role is required") UserRole role) {
    }

    public record RefreshRequest(@NotBlank(message = "Refresh token is required") String refreshToken) {
    }

    public record OtpSendRequest(@NotBlank(message = "Mobile number is required") String mobile) {
    }

    public record OtpVerifyRequest(
            @NotBlank(message = "Mobile number is required") String mobile,
            @NotBlank(message = "OTP is required") String code) {
    }

    public record MobileChangeVerifyRequest(
            @NotBlank(message = "Mobile number is required") String mobile,
            @NotBlank(message = "OTP is required") String code) {
    }

    public record ProfileUpdateRequest(
            String name,
            String email,
            String shopName,
            String address,
            Double latitude,
            Double longitude) {
    }

    public record AuthResponse(
            String accessToken,
            String refreshToken,
            long expiresInSeconds,
            UserDto user) {
    }

    public record OtpSentResponse(long expiresInSeconds) {
    }

    public record PhotoResponse(String photoUrl) {
    }

    public record DeletionResponse(Instant scheduledFor) {
    }
}
