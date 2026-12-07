package com.sahayak.notifications.domain;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.Table;

import java.time.Instant;
import java.util.UUID;

@Entity
@Table(name = "device_tokens")
public class DeviceToken {

    @Id
    @Column(length = 512)
    private String token;

    @Column(name = "user_id", nullable = false)
    private UUID userId;

    @Column(nullable = false, length = 20)
    private String platform;

    @Column(name = "created_at", nullable = false)
    private Instant createdAt;

    protected DeviceToken() {
    }

    public DeviceToken(String token, UUID userId, String platform, Instant createdAt) {
        this.token = token;
        this.userId = userId;
        this.platform = platform;
        this.createdAt = createdAt;
    }

    public void reassignTo(UUID newUserId, String newPlatform, Instant now) {
        this.userId = newUserId;
        this.platform = newPlatform;
        this.createdAt = now;
    }

    public String getToken() {
        return token;
    }

    public UUID getUserId() {
        return userId;
    }
}
