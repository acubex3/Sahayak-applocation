package com.sahayak.booking.service;

import com.sahayak.booking.domain.SupportTicket;
import com.sahayak.booking.repository.SupportTicketRepository;
import com.sahayak.booking.security.AuthUser;
import com.sahayak.booking.web.dto.SupportDtos.CreateTicketRequest;
import com.sahayak.booking.web.dto.SupportDtos.TicketDto;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Clock;
import java.time.ZoneOffset;
import java.util.List;
import java.util.UUID;

@Service
public class SupportService {

    private final SupportTicketRepository tickets;
    private final Clock clock;

    public SupportService(SupportTicketRepository tickets, Clock clock) {
        this.tickets = tickets;
        this.clock = clock;
    }

    @Transactional
    public TicketDto create(AuthUser user, CreateTicketRequest request) {
        var now = clock.instant();
        long sequence = tickets.nextReferenceNumber();
        String reference = "SUP-" + now.atZone(ZoneOffset.UTC).getYear() + "-" + sequence;
        SupportTicket ticket = new SupportTicket(UUID.randomUUID(), user.id(), reference,
                request.category().trim(), request.subject().trim(), request.description().trim(), now);
        ticket.raisedBy(user.isPartner() ? SupportTicket.RequesterType.SAHAYAK : SupportTicket.RequesterType.CUSTOMER,
                request.requesterName());
        ticket = tickets.save(ticket);
        return TicketDto.from(ticket);
    }

    @Transactional(readOnly = true)
    public List<TicketDto> list(AuthUser user) {
        return tickets.findByUserIdOrderByCreatedAtDesc(user.id()).stream().map(TicketDto::from).toList();
    }
}
