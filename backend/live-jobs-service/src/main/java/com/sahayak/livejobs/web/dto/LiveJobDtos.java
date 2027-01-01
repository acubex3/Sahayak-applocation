package com.sahayak.livejobs.web.dto;

import com.sahayak.livejobs.domain.AssignmentStatus;
import com.sahayak.livejobs.domain.LiveJobStatus;
import jakarta.validation.constraints.DecimalMax;
import jakarta.validation.constraints.DecimalMin;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

import java.math.BigDecimal;
import java.time.Instant;
import java.time.LocalDate;
import java.util.List;
import java.util.UUID;

public final class LiveJobDtos {

    private LiveJobDtos() {
    }

    public record CategoryDto(String id, String name) {
    }

    public record CreateJobRequest(
            @NotBlank @Size(max = 120) String title,
            @NotBlank @Size(max = 64) String categoryId,
            @NotBlank @Size(max = 4000) String description,
            @NotBlank @Size(max = 120) String experiencePreferred,
            @Min(1) @Max(50000) int dailyRateInr,
            @Min(1) @Max(90) int durationDays,
            @Min(1) @Max(100) int workersNeeded,
            @NotNull LocalDate startDate,
            @NotBlank @Size(max = 100) String workingHours,
            @NotBlank @Size(max = 120) String area,
            @NotBlank @Size(max = 120) String city,
            @Size(max = 6) String pincode,
            @Size(max = 255) String landmarkNote,
            @DecimalMin("-90.0") @DecimalMax("90.0") Double latitude,
            @DecimalMin("-180.0") @DecimalMax("180.0") Double longitude,
            Instant expiresAt,
            String customCategory) {
    }

    public record LiveJobDto(
            UUID id,
            String jobCode,
            String title,
            String categoryId,
            String category,
            String description,
            String fullDetails,
            String experiencePreferred,
            String clientName,
            String clientInitials,
            boolean clientVerified,
            long clientJobsPosted,
            BigDecimal clientRating,
            String area,
            String city,
            String pincode,
            String landmarkNote,
            Double distanceKm,
            Double latitude,
            Double longitude,
            int dailyRateInr,
            int durationDays,
            int totalVacancies,
            int acceptedCount,
            LiveJobStatus status,
            LocalDate startDate,
            String workingHours,
            Instant expiresAt,
            Instant createdAt,
            boolean promotionalAccess,
            String customCategory,
            boolean viewerIsOwner) {
    }

    public record MyPostedJobsDto(List<LiveJobDto> jobs, long totalPosted, long activeJobs,
                                  long workersAccepted, long completedJobs) {
    }

    public record ApplicantDto(
            UUID id,
            UUID jobId,
            String name,
            String initials,
            boolean verified,
            String primarySkill,
            Integer experienceYears,
            BigDecimal rating,
            Double distanceKm,
            Instant acceptedAt,
            Integer jobsCompleted,
            String bio,
            List<String> skills) {
    }

    public record WorkItemDto(
            UUID id,
            UUID jobId,
            String title,
            int dailyRateInr,
            int totalDays,
            String clientName,
            String clientMobile,
            String locationLabel,
            String locationAddress,
            AssignmentStatus status,
            String paymentStatus,
            LocalDate startDate) {
    }

    public record EarningsDto(
            List<WorkItemDto> workItems,
            long totalEstimatedInr,
            long completedEstimatedInr,
            long upcomingEstimatedInr,
            int averageDailyRateInr) {
    }

    public record BillingDto(
            boolean billingConfigured,
            long outstandingBalanceInr,
            String dueDateLabel,
            long jobsCompleted,
            int freeAllowanceUsed,
            Integer freeAllowanceTotal,
            long totalChargesInr,
            long amountPaidInr,
            List<BillingInvoiceDto> invoices) {
    }

    public record BillingInvoiceDto(String invoiceId, String periodAndMeta, long amountInr, String status) {
    }

    public record NotificationDto(UUID id, UUID jobId, String title, String body,
                                  Instant createdAt, boolean unread) {
    }

    public record ReportRequest(
            @NotNull UUID jobId,
            UUID targetUserId,
            @NotBlank @Size(max = 1000) String reason) {
    }

    public record ReportReceipt(UUID id, Instant createdAt) {
    }

    public record BlockRequest(UUID targetUserId) {
    }

    public record BlockedUserDto(UUID id, String name, Instant blockedAt) {
    }
}
