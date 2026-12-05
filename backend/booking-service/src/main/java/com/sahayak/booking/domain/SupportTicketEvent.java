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
@Table(name = "support_ticket_events")
@Getter
@NoArgsConstructor
public class SupportTicketEvent {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(name = "ticket_id", nullable = false)
    private UUID ticketId;

    @Column(nullable = false)
    private String action;

    @Column(nullable = false, length = 160)
    private String actor;

    @Column(name = "created_at", nullable = false)
    private Instant createdAt;

    public SupportTicketEvent(UUID ticketId, String action, String actor, Instant createdAt) {
        this.ticketId = ticketId;
        this.action = action;
        this.actor = actor;
        this.createdAt = createdAt;
    }
}
