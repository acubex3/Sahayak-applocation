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
@Table(name = "live_job_notifications")
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class LiveJobNotification {

    @Id
    private UUID id;

    @Column(name = "user_id", nullable = false)
    private UUID userId;

    @Column(name = "job_id")
    private UUID jobId;

    @Column(nullable = false, length = 120)
    private String title;

    @Column(nullable = false, length = 500)
    private String body;

    @Column(name = "is_read", nullable = false)
    private boolean read;

    @Column(name = "created_at", nullable = false)
    private Instant createdAt;

    public static LiveJobNotification create(UUID userId, UUID jobId, String title, String body, Instant now) {
        LiveJobNotification notification = new LiveJobNotification();
        notification.id = UUID.randomUUID();
        notification.userId = userId;
        notification.jobId = jobId;
        notification.title = title;
        notification.body = body;
        notification.createdAt = now;
        return notification;
    }

    public void markRead() {
        read = true;
    }
}
