package com.sahayak.livejobs.domain;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import jakarta.persistence.UniqueConstraint;
import lombok.AccessLevel;
import lombok.Getter;
import lombok.NoArgsConstructor;

import java.time.Instant;
import java.util.UUID;

@Entity
@Table(name = "live_job_assignments",
        uniqueConstraints = @UniqueConstraint(name = "uq_live_job_assignment_worker", columnNames = {"job_id", "worker_id"}))
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class LiveJobAssignment {

    @Id
    private UUID id;

    @Column(name = "job_id", nullable = false)
    private UUID jobId;

    @Column(name = "worker_id", nullable = false)
    private UUID workerId;

    @Column(name = "worker_name", nullable = false, length = 120)
    private String workerName;

    @Column(name = "worker_verified", nullable = false)
    private boolean workerVerified;

    @Column(name = "distance_km")
    private Double distanceKm;

    @Enumerated(EnumType.STRING)
    @Column(nullable = false, length = 24)
    private AssignmentStatus status;

    @Column(name = "accepted_at", nullable = false)
    private Instant acceptedAt;

    @Column(name = "completed_at")
    private Instant completedAt;

    public static LiveJobAssignment accept(UUID jobId, UUID workerId, String workerName,
                                           boolean workerVerified, Double distanceKm, Instant now) {
        LiveJobAssignment assignment = new LiveJobAssignment();
        assignment.id = UUID.randomUUID();
        assignment.jobId = jobId;
        assignment.workerId = workerId;
        assignment.workerName = workerName;
        assignment.workerVerified = workerVerified;
        assignment.distanceKm = distanceKm;
        assignment.status = AssignmentStatus.UPCOMING;
        assignment.acceptedAt = now;
        return assignment;
    }

    public void markInProgress() {
        if (status == AssignmentStatus.UPCOMING) {
            status = AssignmentStatus.IN_PROGRESS;
        }
    }

    public void complete(Instant now) {
        status = AssignmentStatus.COMPLETED;
        completedAt = now;
    }
}
