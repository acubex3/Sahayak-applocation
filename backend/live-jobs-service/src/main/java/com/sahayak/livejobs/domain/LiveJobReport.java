package com.sahayak.livejobs.domain;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import lombok.AccessLevel;
import lombok.Getter;
import lombok.NoArgsConstructor;

import java.time.Instant;
import java.util.UUID;

@Entity
@Table(name = "live_job_reports")
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class LiveJobReport {

    @Id
    private UUID id;

    @Column(name = "reporter_id", nullable = false)
    private UUID reporterId;

    @Column(name = "target_user_id")
    private UUID targetUserId;

    @Column(name = "job_id", nullable = false)
    private UUID jobId;

    @Column(nullable = false, length = 1000)
    private String reason;

    @Column(name = "created_at", nullable = false)
    private Instant createdAt;

    public static LiveJobReport create(UUID reporterId, UUID targetUserId, UUID jobId,
                                       String reason, Instant now) {
        LiveJobReport report = new LiveJobReport();
        report.id = UUID.randomUUID();
        report.reporterId = reporterId;
        report.targetUserId = targetUserId;
        report.jobId = jobId;
        report.reason = reason;
        report.createdAt = now;
        return report;
    }
}
