package com.sahayak.booking.domain;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import lombok.Getter;
import lombok.NoArgsConstructor;

import java.time.Instant;
import java.util.UUID;

@Entity
@Table(name = "booking_interventions")
@Getter
@NoArgsConstructor
public class BookingIntervention {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(name = "booking_id", nullable = false)
    private UUID bookingId;

    @Column(name = "intervention_type", nullable = false, length = 64)
    private String interventionType;

    @Column(nullable = false)
    private String note;

    @Column(name = "performed_by", nullable = false, length = 160)
    private String performedBy;

    @Column(name = "created_at", nullable = false)
    private Instant createdAt;

    public BookingIntervention(UUID bookingId, String interventionType, String note, String performedBy,
                               Instant createdAt) {
        this.bookingId = bookingId;
        this.interventionType = interventionType;
        this.note = note;
        this.performedBy = performedBy;
        this.createdAt = createdAt;
    }
}
