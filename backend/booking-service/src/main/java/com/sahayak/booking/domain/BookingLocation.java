package com.sahayak.booking.domain;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import lombok.Getter;
import lombok.NoArgsConstructor;

import java.time.Instant;
import java.util.UUID;

/** Latest position a partner shared for a booking while travelling. */
@Entity
@Table(name = "booking_locations")
@Getter
@NoArgsConstructor
public class BookingLocation {

    @Id
    @Column(name = "booking_id", nullable = false)
    private UUID bookingId;

    @Column(nullable = false)
    private double lat;

    @Column(nullable = false)
    private double lng;

    @Column(name = "eta_minutes")
    private Integer etaMinutes;

    @Column(name = "updated_at", nullable = false)
    private Instant updatedAt;

    public BookingLocation(UUID bookingId, double lat, double lng, Integer etaMinutes, Instant updatedAt) {
        this.bookingId = bookingId;
        this.lat = lat;
        this.lng = lng;
        this.etaMinutes = etaMinutes;
        this.updatedAt = updatedAt;
    }

    public void update(double lat, double lng, Integer etaMinutes, Instant updatedAt) {
        this.lat = lat;
        this.lng = lng;
        this.etaMinutes = etaMinutes;
        this.updatedAt = updatedAt;
    }
}
