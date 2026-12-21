package com.sahayak.auth.web.dto;

import com.sahayak.auth.domain.UserRole;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

import java.time.Instant;
import java.time.LocalDate;
import java.util.List;
import java.util.UUID;

/** Request and response payloads for the auth and profile endpoints. */
public final class AuthDtos {

    private AuthDtos() {
    }

    public record RegisterCustomerRequest(
            @NotBlank(message = "Name is required") String name,
            @NotBlank(message = "Mobile number is required") String mobile,
            @NotBlank(message = "Email is required") String email,
            @NotBlank(message = "Password is required") String password,
            @NotNull(message = "Date of birth is required") LocalDate dateOfBirth,
            boolean termsAccepted,
            String address,
            Double latitude,
            Double longitude,
            @NotBlank(message = "Verify your mobile number to continue") String phoneToken) {
    }

    public record RegisterSahayakRequest(
            @NotBlank(message = "Name is required") String name,
            @NotBlank(message = "Mobile number is required") String mobile,
            @NotBlank(message = "Email is required") String email,
            @NotBlank(message = "Password is required") String password,
            @NotNull(message = "Date of birth is required") LocalDate dateOfBirth,
            @NotBlank(message = "Please choose the service category you offer") String categoryId,
            String shopName,
            String address,
            @NotNull(message = "Latitude is required") Double latitude,
            @NotNull(message = "Longitude is required") Double longitude,
            String idProofUrl,
            boolean termsAccepted,
            @NotBlank(message = "Verify your mobile number to continue") String phoneToken) {
    }

    public record ResetPasswordRequest(
            @NotBlank(message = "Phone verification is required") String phoneToken,
            @NotBlank(message = "New password is required") String newPassword) {
    }

    public record MobileCheckRequest(@NotBlank(message = "Mobile number is required") String mobile) {
    }

    public record LoginRequest(
            @NotBlank(message = "Email or mobile number is required") String email,
            @NotBlank(message = "Password is required") String password,
            @NotNull(message = "Role is required") UserRole role) {
    }

    public record AdminAccountCredentialsRequest(
            @Size(max = 32) String mobile,
            @Size(max = 72) String password) {
    }

    public record GoogleSignInRequest(
            @NotBlank(message = "Google sign-in token is required") String idToken,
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

    public record DocumentResponse(String reference) {
    }

    public record CompleteProfileRequest(
            @NotBlank(message = "Mobile number is required") String mobile,
            @NotBlank(message = "OTP is required") String code,
            @NotNull(message = "Date of birth is required") LocalDate dateOfBirth,
            String address,
            Double latitude,
            Double longitude,
            String categoryId,
            String shopName,
            String idProofUrl,
            boolean termsAccepted) {
    }

    public record DeletionResponse(Instant scheduledFor) {
    }

    public record ChangePasswordRequest(
            @NotBlank(message = "Current password is required") String currentPassword,
            @NotBlank(message = "New password is required") String newPassword) {
    }

    /** An empty name clears the nominee. */
    public record NomineeRequest(
            @Size(max = 120, message = "Nominee name must be at most 120 characters") String name,
            @Size(max = 40, message = "Relation must be at most 40 characters") String relation,
            String mobile) {
    }

    public record PrivacyRequestCreate(
            @NotBlank(message = "Please choose a request type") String type,
            @NotBlank(message = "Please describe your request")
            @Size(max = 2000, message = "Message must be at most 2000 characters") String message) {
    }

    public record PrivacyRequestDto(
            UUID id,
            String type,
            String message,
            String status,
            Instant dueAt,
            Instant createdAt,
            Instant resolvedAt) {
    }

    public record AccountExport(
            UserDto profile,
            String policyVersion,
            Instant termsAcceptedAt,
            List<PrivacyRequestDto> privacyRequests,
            String notice) {
    }
}
