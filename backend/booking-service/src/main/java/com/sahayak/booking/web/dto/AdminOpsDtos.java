package com.sahayak.booking.web.dto;

import com.sahayak.booking.domain.BookingIntervention;
import com.sahayak.booking.domain.SupportTicket;
import com.sahayak.booking.domain.SupportTicketEvent;
import com.sahayak.booking.domain.SupportTicketMessage;
import com.sahayak.booking.web.dto.BookingDtos.BookingDto;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

import java.time.Instant;
import java.util.List;
import java.util.UUID;

/** Payloads exchanged with admin-service on the internal admin API. */
public final class AdminOpsDtos {

    private AdminOpsDtos() {
    }

    public record BookingDetailDto(BookingDto booking, List<InterventionDto> interventions) {
    }

    public record InterventionDto(Long id, String type, String note, String performedBy, Instant createdAt) {

        public static InterventionDto from(BookingIntervention i) {
            return new InterventionDto(i.getId(), i.getInterventionType(), i.getNote(), i.getPerformedBy(),
                    i.getCreatedAt());
        }
    }

    public record InterventionRequest(
            @NotBlank @Size(max = 64) String type,
            @Size(max = 1000) String note,
            @NotBlank @Size(max = 160) String performedBy) {
    }

    public record RescheduleRequest(
            @NotNull Instant scheduledAt,
            @NotBlank @Size(max = 160) String performedBy) {
    }

    public record CancelRequest(
            @Size(max = 1000) String note,
            @NotBlank @Size(max = 160) String performedBy) {
    }

    public record TicketDto(
            UUID id,
            String reference,
            String category,
            String subject,
            String description,
            String status,
            String priority,
            String requesterType,
            String requesterName,
            String requesterId,
            UUID bookingId,
            String assignedStaff,
            Instant createdAt,
            Instant updatedAt) {

        public static TicketDto from(SupportTicket t) {
            return new TicketDto(t.getId(), t.getReference(), t.getCategory(), t.getSubject(),
                    t.getDescription(), t.getStatus().name(), t.getPriority().name(),
                    t.getRequesterType().name(), t.getRequesterName(), t.getRequesterId(), t.getBookingId(),
                    t.getAssignedStaff(), t.getCreatedAt(), t.getUpdatedAt());
        }
    }

    public record MessageDto(Long id, String senderName, String senderType, String body, boolean internal,
                             Instant createdAt) {

        public static MessageDto from(SupportTicketMessage m) {
            return new MessageDto(m.getId(), m.getSenderName(), m.getSenderType().name(), m.getBody(),
                    m.isInternal(), m.getCreatedAt());
        }
    }

    public record EventDto(Long id, String action, String actor, Instant createdAt) {

        public static EventDto from(SupportTicketEvent e) {
            return new EventDto(e.getId(), e.getAction(), e.getActor(), e.getCreatedAt());
        }
    }

    public record TicketDetailDto(TicketDto ticket, List<MessageDto> messages, List<EventDto> events) {
    }

    public record CreateTicketRequest(
            @NotBlank @Size(max = 80) String category,
            @NotBlank @Size(max = 160) String subject,
            @NotBlank @Size(max = 1000) String description,
            @NotBlank String requesterType,
            @NotBlank @Size(max = 120) String requesterName,
            String priority,
            UUID bookingId,
            @NotBlank @Size(max = 160) String performedBy) {
    }

    public record MessageRequest(
            @NotBlank @Size(max = 2000) String body,
            boolean internal,
            @NotBlank @Size(max = 160) String senderName) {
    }

    public record AssignRequest(@Size(max = 120) String staffName, @NotBlank @Size(max = 160) String performedBy) {
    }

    public record StatusRequest(
            String status,
            String priority,
            @NotBlank @Size(max = 160) String performedBy) {
    }
}
