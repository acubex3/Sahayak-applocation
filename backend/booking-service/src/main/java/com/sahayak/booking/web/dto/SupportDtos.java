package com.sahayak.booking.web.dto;

import com.sahayak.booking.domain.SupportTicket;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

import java.time.Instant;
import java.util.UUID;

public final class SupportDtos {

    private SupportDtos() {
    }

    public record CreateTicketRequest(
            @NotBlank @Size(max = 80) String category,
            @NotBlank @Size(max = 160) String subject,
            @NotBlank @Size(max = 1000) String description,
            @Size(max = 120) String requesterName) {
    }

    public record TicketDto(
            UUID id,
            String reference,
            String category,
            String subject,
            String description,
            String status,
            Instant createdAt) {

        public static TicketDto from(SupportTicket t) {
            return new TicketDto(t.getId(), t.getReference(), t.getCategory(), t.getSubject(),
                    t.getDescription(), t.getStatus().name(), t.getCreatedAt());
        }
    }
}
