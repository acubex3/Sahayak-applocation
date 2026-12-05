package com.sahayak.booking.domain;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import lombok.Getter;
import lombok.NoArgsConstructor;

import java.time.Instant;
import java.time.LocalDate;
import java.util.UUID;

/** A day off (null start/end minutes) or a time range the sahayak cannot take jobs in. */
@Entity
@Table(name = "partner_blocks")
@Getter
@NoArgsConstructor
public class PartnerBlock {

    @Id
    @Column(nullable = false)
    private UUID id;

    @Column(name = "sahayak_id", nullable = false, length = 64)
    private String sahayakId;

    @Column(name = "block_date", nullable = false)
    private LocalDate blockDate;

    @Column(name = "start_minute")
    private Integer startMinute;

    @Column(name = "end_minute")
    private Integer endMinute;

    @Column(nullable = false, length = 160)
    private String reason;

    @Column(name = "created_at", nullable = false)
    private Instant createdAt;

    public PartnerBlock(UUID id, String sahayakId, LocalDate blockDate, Integer startMinute, Integer endMinute,
                        String reason, Instant createdAt) {
        this.id = id;
        this.sahayakId = sahayakId;
        this.blockDate = blockDate;
        this.startMinute = startMinute;
        this.endMinute = endMinute;
        this.reason = reason;
        this.createdAt = createdAt;
    }

    public boolean isFullDay() {
        return startMinute == null || endMinute == null;
    }
}
