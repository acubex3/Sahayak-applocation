package com.sahayak.booking.domain;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import lombok.Getter;
import lombok.NoArgsConstructor;

import java.util.UUID;

/** One weekly schedule row for a sahayak. weekday: 1 = Monday .. 7 = Sunday. */
@Entity
@Table(name = "partner_working_hours")
@Getter
@NoArgsConstructor
public class PartnerWorkingHours {

    @Id
    @Column(nullable = false)
    private UUID id;

    @Column(name = "sahayak_id", nullable = false, length = 64)
    private String sahayakId;

    @Column(nullable = false)
    private int weekday;

    @Column(name = "is_working", nullable = false)
    private boolean working;

    @Column(name = "start_minute", nullable = false)
    private int startMinute;

    @Column(name = "end_minute", nullable = false)
    private int endMinute;

    @Column(name = "break_start_minute")
    private Integer breakStartMinute;

    @Column(name = "break_end_minute")
    private Integer breakEndMinute;

    @Column(name = "slot_duration_minutes", nullable = false)
    private int slotDurationMinutes;

    @Column(name = "buffer_minutes", nullable = false)
    private int bufferMinutes;

    public PartnerWorkingHours(UUID id, String sahayakId, int weekday, boolean working, int startMinute,
                               int endMinute, Integer breakStartMinute, Integer breakEndMinute,
                               int slotDurationMinutes, int bufferMinutes) {
        this.id = id;
        this.sahayakId = sahayakId;
        this.weekday = weekday;
        this.working = working;
        this.startMinute = startMinute;
        this.endMinute = endMinute;
        this.breakStartMinute = breakStartMinute;
        this.breakEndMinute = breakEndMinute;
        this.slotDurationMinutes = slotDurationMinutes;
        this.bufferMinutes = bufferMinutes;
    }

    public void update(boolean working, int startMinute, int endMinute, Integer breakStartMinute,
                       Integer breakEndMinute, int slotDurationMinutes, int bufferMinutes) {
        this.working = working;
        this.startMinute = startMinute;
        this.endMinute = endMinute;
        this.breakStartMinute = breakStartMinute;
        this.breakEndMinute = breakEndMinute;
        this.slotDurationMinutes = slotDurationMinutes;
        this.bufferMinutes = bufferMinutes;
    }
}
