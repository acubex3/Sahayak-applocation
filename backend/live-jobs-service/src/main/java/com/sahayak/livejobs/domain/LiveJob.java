package com.sahayak.livejobs.domain;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import jakarta.persistence.Version;
import lombok.AccessLevel;
import lombok.Getter;
import lombok.NoArgsConstructor;

import java.time.Instant;
import java.time.LocalDate;
import java.util.UUID;

@Entity
@Table(name = "live_jobs")
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class LiveJob {

    @Id
    private UUID id;

    @Column(name = "job_code", nullable = false, unique = true, length = 32)
    private String jobCode;

    @Column(nullable = false, length = 120)
    private String title;

    @Column(name = "category_id", nullable = false, length = 64)
    private String categoryId;

    @Column(name = "category_name", nullable = false, length = 80)
    private String categoryName;

    @Column(name = "custom_category", length = 50)
    private String customCategory;

    @Column(nullable = false, columnDefinition = "TEXT")
    private String description;

    @Column(name = "experience_preferred", nullable = false, length = 120)
    private String experiencePreferred;

    @Column(name = "client_id", nullable = false)
    private UUID clientId;

    @Column(name = "client_name", nullable = false, length = 120)
    private String clientName;

    @Column(name = "client_mobile", length = 32)
    private String clientMobile;

    @Column(name = "client_verified", nullable = false)
    private boolean clientVerified;

    @Column(name = "area", nullable = false, length = 120)
    private String area;

    @Column(name = "city", nullable = false, length = 120)
    private String city;

    @Column(name = "pincode", length = 6)
    private String pincode;

    @Column(name = "landmark_note", nullable = false, length = 255)
    private String landmarkNote;

    private Double latitude;
    private Double longitude;

    @Column(name = "daily_rate_inr", nullable = false)
    private int dailyRateInr;

    @Column(name = "duration_days", nullable = false)
    private int durationDays;

    @Column(name = "total_vacancies", nullable = false)
    private int totalVacancies;

    @Column(name = "accepted_count", nullable = false)
    private int acceptedCount;

    @Column(name = "start_date", nullable = false)
    private LocalDate startDate;

    @Column(name = "working_hours", nullable = false, length = 100)
    private String workingHours;

    @Enumerated(EnumType.STRING)
    @Column(nullable = false, length = 32)
    private LiveJobStatus status;

    @Column(name = "created_at", nullable = false)
    private Instant createdAt;

    @Column(name = "updated_at", nullable = false)
    private Instant updatedAt;

    @Column(name = "expires_at")
    private Instant expiresAt;

    @Column(name = "promotional_access", nullable = false)
    private boolean promotionalAccess;

    @Version
    @Column(nullable = false)
    private long version;

    public static LiveJob create(String jobCode, String title, String categoryId, String categoryName,
                                 String description, String experiencePreferred, UUID clientId, String clientName,
                                 boolean clientVerified, String area, String city, String pincode, String landmarkNote,
                                 Double latitude, Double longitude, int dailyRateInr, int durationDays,
                                 int totalVacancies, LocalDate startDate, String workingHours,
                                 Instant expiresAt, Instant now) {
        return create(jobCode, title, categoryId, categoryName, description, experiencePreferred,
                clientId, clientName, null, clientVerified, area, city, pincode, landmarkNote,
                latitude, longitude, dailyRateInr, durationDays, totalVacancies, startDate,
                workingHours, expiresAt, now);
    }

    public static LiveJob create(String jobCode, String title, String categoryId, String categoryName,
                                 String description, String experiencePreferred, UUID clientId, String clientName,
                                 String clientMobile, boolean clientVerified, String area, String city, String pincode,
                                 String landmarkNote, Double latitude, Double longitude, int dailyRateInr,
                                 int durationDays, int totalVacancies, LocalDate startDate, String workingHours,
                                 Instant expiresAt, Instant now) {
        return createWithCustomCategory(jobCode, title, categoryId, categoryName, null,
                description, experiencePreferred, clientId, clientName, clientMobile, clientVerified,
                area, city, pincode, landmarkNote, latitude, longitude, dailyRateInr, durationDays,
                totalVacancies, startDate, workingHours, expiresAt, now);
    }

    public static LiveJob createWithCustomCategory(
            String jobCode, String title, String categoryId, String categoryName, String customCategory,
            String description, String experiencePreferred, UUID clientId, String clientName,
            String clientMobile, boolean clientVerified, String area, String city, String pincode,
            String landmarkNote, Double latitude, Double longitude, int dailyRateInr, int durationDays,
            int totalVacancies, LocalDate startDate, String workingHours, Instant expiresAt, Instant now) {
        LiveJob job = new LiveJob();
        job.id = UUID.randomUUID();
        job.jobCode = jobCode;
        job.title = title;
        job.categoryId = categoryId;
        job.categoryName = categoryName;
        job.customCategory = customCategory;
        job.description = description;
        job.experiencePreferred = experiencePreferred;
        job.clientId = clientId;
        job.clientName = clientName;
        job.clientMobile = clientMobile;
        job.clientVerified = clientVerified;
        job.area = area;
        job.city = city;
        job.pincode = pincode;
        job.landmarkNote = landmarkNote;
        job.latitude = latitude;
        job.longitude = longitude;
        job.dailyRateInr = dailyRateInr;
        job.durationDays = durationDays;
        job.totalVacancies = totalVacancies;
        job.startDate = startDate;
        job.workingHours = workingHours;
        job.status = LiveJobStatus.OPEN;
        job.createdAt = now;
        job.updatedAt = now;
        job.expiresAt = expiresAt;
        return job;
    }

    public static LiveJob create(String jobCode, String title, String categoryId, String categoryName,
                                 String description, String experiencePreferred, UUID clientId, String clientName,
                                 boolean clientVerified, String area, String city, String pincode, String landmarkNote,
                                 Double latitude, Double longitude, int dailyRateInr, int durationDays,
                                 int totalVacancies, LocalDate startDate, String workingHours, Instant now) {
        return create(jobCode, title, categoryId, categoryName, description, experiencePreferred,
                clientId, clientName, clientVerified, area, city, pincode, landmarkNote,
                latitude, longitude, dailyRateInr, durationDays, totalVacancies, startDate,
                workingHours, null, now);
    }

    public void markExpired(Instant now) {
        if (status != LiveJobStatus.CANCELLED && status != LiveJobStatus.COMPLETED) {
            status = LiveJobStatus.EXPIRED;
            updatedAt = now;
        }
    }

    public void markPromotionalAccess() {
        promotionalAccess = true;
    }

    public void acceptWorker(Instant now) {
        if (acceptedCount >= totalVacancies) {
            throw new IllegalStateException("No vacancies remain");
        }
        acceptedCount++;
        status = acceptedCount == totalVacancies
                ? LiveJobStatus.FULLY_FILLED
                : LiveJobStatus.PARTIALLY_FILLED;
        updatedAt = now;
    }

    public void cancel(Instant now) {
        status = LiveJobStatus.CANCELLED;
        updatedAt = now;
    }

    public void markInProgress(Instant now) {
        status = LiveJobStatus.IN_PROGRESS;
        updatedAt = now;
    }

    public void markCompleted(Instant now) {
        status = LiveJobStatus.COMPLETED;
        updatedAt = now;
    }
}
