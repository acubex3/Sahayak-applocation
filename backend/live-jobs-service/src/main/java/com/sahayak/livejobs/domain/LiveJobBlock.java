package com.sahayak.livejobs.domain;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import jakarta.persistence.UniqueConstraint;
import lombok.AccessLevel;
import lombok.Getter;
import lombok.NoArgsConstructor;

import java.time.Instant;
import java.util.UUID;

@Entity
@Table(name = "live_job_user_blocks",
        uniqueConstraints = @UniqueConstraint(
                name = "uq_live_job_user_block", columnNames = {"blocker_id", "blocked_user_id"}))
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class LiveJobBlock {

    @Id
    private UUID id;

    @Column(name = "blocker_id", nullable = false)
    private UUID blockerId;

    @Column(name = "blocked_user_id", nullable = false)
    private UUID blockedUserId;

    @Column(name = "blocked_user_name", nullable = false, length = 120)
    private String blockedUserName;

    @Column(name = "created_at", nullable = false)
    private Instant createdAt;

    public LiveJobBlock(UUID blockerId, UUID blockedUserId, String blockedUserName, Instant createdAt) {
        this.id = UUID.randomUUID();
        this.blockerId = blockerId;
        this.blockedUserId = blockedUserId;
        this.blockedUserName = blockedUserName;
        this.createdAt = createdAt;
    }
}
