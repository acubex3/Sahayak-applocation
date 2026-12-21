package com.sahayak.admin.domain;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import lombok.AccessLevel;
import lombok.Getter;
import lombok.NoArgsConstructor;

import java.time.Instant;
import java.util.UUID;

@Entity
@Table(name = "admin_notification_broadcast")
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class AdminNotificationBroadcast {

    @Id
    private UUID id;

    @Enumerated(EnumType.STRING)
    @Column(nullable = false, length = 20)
    private NotificationAudience audience;

    @Column(nullable = false, length = 160)
    private String title;

    @Column(nullable = false, length = 1000)
    private String body;

    @Column(nullable = false)
    private int recipients;

    @Column(name = "push_configured", nullable = false)
    private boolean pushConfigured;

    @Column(name = "push_devices", nullable = false)
    private int pushDevices;

    @Column(name = "push_sent", nullable = false)
    private int pushSent;

    @Column(name = "push_failed", nullable = false)
    private int pushFailed;

    @Column(nullable = false, length = 16)
    private String status;

    @Column(name = "created_by", nullable = false, length = 255)
    private String createdBy;

    @Column(name = "created_at", nullable = false)
    private Instant createdAt;

    public AdminNotificationBroadcast(NotificationAudience audience, String title, String body, String createdBy) {
        this.id = UUID.randomUUID();
        this.audience = audience;
        this.title = title;
        this.body = body;
        this.createdBy = createdBy;
        this.recipients = 0;
        this.status = "SENDING";
        this.createdAt = Instant.now();
    }

    public void updateProgress(int recipients, boolean pushConfigured, int pushDevices, int pushSent, int pushFailed) {
        this.recipients = recipients;
        this.pushConfigured = pushConfigured;
        this.pushDevices = pushDevices;
        this.pushSent = pushSent;
        this.pushFailed = pushFailed;
    }

    public void markSent(int recipients, boolean pushConfigured, int pushDevices, int pushSent, int pushFailed) {
        this.recipients = recipients;
        this.pushConfigured = pushConfigured;
        this.pushDevices = pushDevices;
        this.pushSent = pushSent;
        this.pushFailed = pushFailed;
        this.status = "SENT";
    }

    public void markFailed(int recipients, boolean pushConfigured, int pushDevices, int pushSent, int pushFailed) {
        this.recipients = recipients;
        this.pushConfigured = pushConfigured;
        this.pushDevices = pushDevices;
        this.pushSent = pushSent;
        this.pushFailed = pushFailed;
        this.status = "FAILED";
    }
}
