package com.sahayak.booking.domain;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import lombok.Getter;
import lombok.NoArgsConstructor;

import java.time.Instant;
import java.util.UUID;

@Entity
@Table(name = "support_ticket_messages")
@Getter
@NoArgsConstructor
public class SupportTicketMessage {

    public enum SenderType {
        CUSTOMER, SAHAYAK, SUPPORT, INTERNAL_NOTE
    }

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(name = "ticket_id", nullable = false)
    private UUID ticketId;

    @Column(name = "sender_name", nullable = false, length = 160)
    private String senderName;

    @Enumerated(EnumType.STRING)
    @Column(name = "sender_type", nullable = false, length = 16)
    private SenderType senderType;

    @Column(nullable = false)
    private String body;

    @Column(nullable = false)
    private boolean internal;

    @Column(name = "created_at", nullable = false)
    private Instant createdAt;

    public SupportTicketMessage(UUID ticketId, String senderName, SenderType senderType, String body,
                                boolean internal, Instant createdAt) {
        this.ticketId = ticketId;
        this.senderName = senderName;
        this.senderType = senderType;
        this.body = body;
        this.internal = internal;
        this.createdAt = createdAt;
    }
}
