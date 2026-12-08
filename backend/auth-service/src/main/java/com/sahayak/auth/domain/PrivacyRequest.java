package com.sahayak.auth.domain;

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

/** A data-principal request or grievance (DPDP Act s.13 and s.8(10)). */
@Entity
@Table(name = "privacy_requests")
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class PrivacyRequest {

    public enum Type { GRIEVANCE, CORRECTION, ACCESS, OTHER }

    public enum Status { OPEN, RESOLVED }

    @Id
    private UUID id;

    @Column(name = "user_id")
    private UUID userId;

    @Enumerated(EnumType.STRING)
    private Type type;

    private String message;

    @Enumerated(EnumType.STRING)
    private Status status;

    private Instant dueAt;

    private Instant createdAt;

    private Instant resolvedAt;

    public PrivacyRequest(UUID userId, Type type, String message, Instant createdAt, Instant dueAt) {
        this.id = UUID.randomUUID();
        this.userId = userId;
        this.type = type;
        this.message = message;
        this.status = Status.OPEN;
        this.createdAt = createdAt;
        this.dueAt = dueAt;
    }
}
