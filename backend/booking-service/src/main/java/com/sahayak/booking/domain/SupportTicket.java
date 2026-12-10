package com.sahayak.booking.domain;

import com.sahayak.common.error.ApiException;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import lombok.Getter;
import lombok.NoArgsConstructor;

import java.time.Instant;
import java.util.UUID;

@Entity
@Table(name = "support_tickets")
@Getter
@NoArgsConstructor
public class SupportTicket {

    public enum Status {
        OPEN, UNASSIGNED, IN_PROGRESS, WAITING_FOR_CUSTOMER, ESCALATED, RESOLVED, CLOSED
    }

    public enum Priority {
        LOW, MEDIUM, HIGH, CRITICAL
    }

    public enum RequesterType {
        CUSTOMER, SAHAYAK
    }

    @Id
    @Column(nullable = false)
    private UUID id;

    @Column(name = "user_id")
    private UUID userId;

    @Column(nullable = false, unique = true, length = 32)
    private String reference;

    @Column(nullable = false, length = 80)
    private String category;

    @Column(nullable = false, length = 160)
    private String subject;

    @Column(nullable = false)
    private String description;

    @Enumerated(EnumType.STRING)
    @Column(nullable = false, length = 32)
    private Status status;

    @Enumerated(EnumType.STRING)
    @Column(name = "requester_type", nullable = false, length = 16)
    private RequesterType requesterType;

    @Column(name = "requester_name", nullable = false, length = 120)
    private String requesterName;

    @Column(name = "requester_id", length = 64)
    private String requesterId;

    @Enumerated(EnumType.STRING)
    @Column(nullable = false, length = 16)
    private Priority priority;

    @Column(name = "assigned_staff", length = 120)
    private String assignedStaff;

    @Column(name = "booking_id")
    private UUID bookingId;

    @Column(name = "created_at", nullable = false)
    private Instant createdAt;

    @Column(name = "updated_at", nullable = false)
    private Instant updatedAt;

    /** Ticket raised by a customer through the app. */
    public SupportTicket(UUID id, UUID userId, String reference, String category, String subject,
                         String description, Instant createdAt) {
        this.id = id;
        this.userId = userId;
        this.reference = reference;
        this.category = category;
        this.subject = subject;
        this.description = description;
        this.status = Status.OPEN;
        this.requesterType = RequesterType.CUSTOMER;
        this.requesterName = "Customer";
        this.requesterId = userId == null ? null : userId.toString();
        this.priority = Priority.MEDIUM;
        this.createdAt = createdAt;
        this.updatedAt = createdAt;
    }

    /** Records who raised the ticket from the app, so staff see the right requester type and name. */
    public void raisedBy(RequesterType type, String name) {
        this.requesterType = type;
        if (name != null && !name.isBlank()) {
            this.requesterName = name.trim();
        }
    }

    /** Ticket raised by a staff member on behalf of a customer or sahayak. */
    public static SupportTicket raisedByStaff(UUID id, String reference, String category, String subject,
                                              String description, RequesterType requesterType,
                                              String requesterName, Priority priority, UUID bookingId,
                                              Instant now) {
        SupportTicket t = new SupportTicket(id, null, reference, category, subject, description, now);
        t.requesterType = requesterType;
        t.requesterName = requesterName;
        t.requesterId = null;
        t.priority = priority;
        t.bookingId = bookingId;
        return t;
    }

    public void assignTo(String staffName, Instant now) {
        assignedStaff = staffName;
        if (staffName == null) {
            if (status == Status.OPEN || status == Status.IN_PROGRESS) {
                status = Status.UNASSIGNED;
            }
        } else if (status == Status.OPEN || status == Status.UNASSIGNED) {
            status = Status.IN_PROGRESS;
        }
        updatedAt = now;
    }

    public void changeStatus(Status next, Instant now) {
        if (status == Status.CLOSED && next != Status.CLOSED) {
            throw ApiException.conflict("A closed ticket cannot be reopened");
        }
        status = next;
        updatedAt = now;
    }

    public void changePriority(Priority next, Instant now) {
        priority = next;
        updatedAt = now;
    }

    public void touch(Instant now) {
        updatedAt = now;
    }
}
