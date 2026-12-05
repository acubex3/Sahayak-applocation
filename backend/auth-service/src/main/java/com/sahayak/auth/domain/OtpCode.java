package com.sahayak.auth.domain;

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
@Table(name = "otp_codes")
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class OtpCode {

    @Id
    private UUID id;

    private String mobile;

    @Enumerated(EnumType.STRING)
    private OtpPurpose purpose;

    private String codeHash;

    private int attempts;

    private Instant expiresAt;

    private Instant consumedAt;

    private Instant createdAt;

    public OtpCode(String mobile, OtpPurpose purpose, String codeHash, Instant expiresAt) {
        this.id = UUID.randomUUID();
        this.mobile = mobile;
        this.purpose = purpose;
        this.codeHash = codeHash;
        this.expiresAt = expiresAt;
        this.createdAt = Instant.now();
    }

    public boolean isConsumed() {
        return consumedAt != null;
    }

    public boolean isExpired(Instant now) {
        return now.isAfter(expiresAt);
    }

    public void recordFailedAttempt() {
        attempts++;
    }

    public void consume(Instant now) {
        this.consumedAt = now;
    }
}
