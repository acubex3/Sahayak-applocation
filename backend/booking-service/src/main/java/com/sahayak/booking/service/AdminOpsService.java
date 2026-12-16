package com.sahayak.booking.service;

import com.sahayak.booking.domain.Booking;
import com.sahayak.booking.domain.BookingPaymentStatus;
import com.sahayak.booking.domain.BookingIntervention;
import com.sahayak.booking.domain.BookingStatus;
import com.sahayak.booking.domain.SupportTicket;
import com.sahayak.booking.domain.SupportTicketEvent;
import com.sahayak.booking.domain.SupportTicketMessage;
import com.sahayak.booking.repository.BookingInterventionRepository;
import com.sahayak.booking.repository.BookingRepository;
import com.sahayak.booking.repository.SupportTicketEventRepository;
import com.sahayak.booking.repository.SupportTicketMessageRepository;
import com.sahayak.booking.repository.SupportTicketRepository;
import com.sahayak.booking.web.dto.AdminOpsDtos.BookingDetailDto;
import com.sahayak.booking.web.dto.AdminOpsDtos.CreateTicketRequest;
import com.sahayak.booking.web.dto.AdminOpsDtos.EventDto;
import com.sahayak.booking.web.dto.AdminOpsDtos.InterventionDto;
import com.sahayak.booking.web.dto.AdminOpsDtos.MessageDto;
import com.sahayak.booking.web.dto.AdminOpsDtos.TicketDetailDto;
import com.sahayak.booking.web.dto.AdminOpsDtos.TicketDto;
import com.sahayak.booking.web.dto.BookingDtos.BookingDto;
import com.sahayak.common.error.ApiException;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Clock;
import java.time.Instant;
import java.time.ZoneOffset;
import java.util.List;
import java.util.HashMap;
import java.util.Map;
import java.util.UUID;

/** Operations used by admin-service: booking interventions and the support ticket workflow. */
@Service
public class AdminOpsService {

    static final String FORCE_CANCEL = "FORCE_CANCEL";
    public record CustomerSummary(UUID customerId, long totalBookings, long completedBookings,
                                  long paidAmount, long complaintsCount, Double feedbackScore) {
    }

    private final BookingService bookingService;
    private final BookingRepository bookings;
    private final BookingInterventionRepository interventions;
    private final SupportTicketRepository tickets;
    private final SupportTicketMessageRepository messages;
    private final SupportTicketEventRepository events;
    private final Clock clock;

    public AdminOpsService(BookingService bookingService, BookingRepository bookings,
                           BookingInterventionRepository interventions, SupportTicketRepository tickets,
                           SupportTicketMessageRepository messages, SupportTicketEventRepository events,
                           Clock clock) {
        this.bookingService = bookingService;
        this.bookings = bookings;
        this.interventions = interventions;
        this.tickets = tickets;
        this.messages = messages;
        this.events = events;
        this.clock = clock;
    }

    @Transactional(readOnly = true)
    public List<BookingDto> listBookings() {
        return bookings.findTop500ByOrderByCreatedAtDesc().stream().map(BookingDto::from).toList();
    }

    @Transactional(readOnly = true)
    public List<CustomerSummary> customerSummaries() {
        Map<UUID, CustomerSummary> summaries = new HashMap<>();
        for (BookingRepository.CustomerAggregate aggregate :
                bookings.summarizeCustomers(BookingStatus.COMPLETED, BookingPaymentStatus.PAID)) {
            summaries.put(aggregate.getCustomerId(), new CustomerSummary(
                    aggregate.getCustomerId(),
                    aggregate.getTotalBookings(),
                    aggregate.getCompletedBookings(),
                    aggregate.getPaidAmount() == null ? 0 : aggregate.getPaidAmount(),
                    0,
                    aggregate.getFeedbackScore()));
        }
        for (SupportTicketRepository.RequesterTicketCount count : tickets.countGroupedByRequester()) {
            try {
                UUID customerId = UUID.fromString(count.getRequesterId());
                CustomerSummary current = summaries.getOrDefault(
                        customerId, new CustomerSummary(customerId, 0, 0, 0, 0, null));
                summaries.put(customerId, new CustomerSummary(
                        customerId, current.totalBookings(), current.completedBookings(),
                        current.paidAmount(), count.getTicketCount(), current.feedbackScore()));
            } catch (IllegalArgumentException ignored) {
                // Non-user requesters have no customer profile to include in this summary.
            }
        }
        return List.copyOf(summaries.values());
    }

    @Transactional(readOnly = true)
    public BookingDetailDto bookingDetail(UUID id) {
        Booking booking = bookingOrThrow(id);
        return new BookingDetailDto(BookingDto.from(booking), interventionsFor(id));
    }

    @Transactional
    public BookingDetailDto intervene(UUID id, String type, String note, String performedBy) {
        String normalised = type.trim().toUpperCase();
        if (FORCE_CANCEL.equals(normalised)) {
            bookingService.adminCancel(id, cleanNote(note, "Cancelled by support"));
        } else {
            bookingOrThrow(id);
        }
        record(id, normalised, cleanNote(note, normalised), performedBy);
        return bookingDetail(id);
    }

    @Transactional
    public BookingDetailDto reschedule(UUID id, Instant scheduledAt, String performedBy) {
        bookingService.adminReschedule(id, scheduledAt);
        record(id, "RESCHEDULE", "Rescheduled to " + scheduledAt, performedBy);
        return bookingDetail(id);
    }

    @Transactional
    public BookingDetailDto cancel(UUID id, String note, String performedBy) {
        bookingService.adminCancel(id, cleanNote(note, "Cancelled by support"));
        record(id, FORCE_CANCEL, cleanNote(note, "Cancelled by support"), performedBy);
        return bookingDetail(id);
    }

    @Transactional(readOnly = true)
    public List<TicketDto> listTickets() {
        return tickets.findTop500ByOrderByCreatedAtDesc().stream().map(TicketDto::from).toList();
    }

    @Transactional(readOnly = true)
    public TicketDetailDto ticketDetail(UUID id) {
        SupportTicket ticket = ticketOrThrow(id);
        return new TicketDetailDto(TicketDto.from(ticket),
                messages.findByTicketIdOrderByIdAsc(id).stream().map(MessageDto::from).toList(),
                events.findByTicketIdOrderByIdAsc(id).stream().map(EventDto::from).toList());
    }

    @Transactional
    public TicketDetailDto createTicket(CreateTicketRequest req) {
        Instant now = clock.instant();
        SupportTicket.RequesterType requester = parse(SupportTicket.RequesterType.class, req.requesterType(),
                "requesterType");
        SupportTicket.Priority priority = req.priority() == null || req.priority().isBlank()
                ? SupportTicket.Priority.MEDIUM
                : parse(SupportTicket.Priority.class, req.priority(), "priority");
        long sequence = tickets.nextReferenceNumber();
        String reference = "SUP-" + now.atZone(ZoneOffset.UTC).getYear() + "-" + sequence;
        SupportTicket ticket = tickets.save(SupportTicket.raisedByStaff(UUID.randomUUID(), reference,
                req.category().trim(), req.subject().trim(), req.description().trim(), requester,
                req.requesterName().trim(), priority, req.bookingId(), now));
        events.save(new SupportTicketEvent(ticket.getId(), "Ticket created", actor(req.performedBy()), now));
        return ticketDetail(ticket.getId());
    }

    @Transactional
    public TicketDetailDto addMessage(UUID id, String body, boolean internal, String senderName) {
        SupportTicket ticket = ticketOrThrow(id);
        if (ticket.getStatus() == SupportTicket.Status.CLOSED) {
            throw ApiException.conflict("A closed ticket cannot receive replies");
        }
        Instant now = clock.instant();
        SupportTicketMessage.SenderType type = internal
                ? SupportTicketMessage.SenderType.INTERNAL_NOTE
                : SupportTicketMessage.SenderType.SUPPORT;
        messages.save(new SupportTicketMessage(id, senderName.trim(), type, body.trim(), internal, now));
        events.save(new SupportTicketEvent(id, internal ? "Internal note added" : "Reply sent",
                senderName.trim(), now));
        ticket.touch(now);
        return ticketDetail(id);
    }

    @Transactional
    public TicketDetailDto assign(UUID id, String staffName, String performedBy) {
        SupportTicket ticket = ticketOrThrow(id);
        String name = staffName == null || staffName.isBlank() ? null : staffName.trim();
        Instant now = clock.instant();
        ticket.assignTo(name, now);
        events.save(new SupportTicketEvent(id,
                name == null ? "Unassigned" : "Assigned to " + name, actor(performedBy), now));
        return ticketDetail(id);
    }

    @Transactional
    public TicketDetailDto updateStatus(UUID id, String status, String priority, String performedBy) {
        SupportTicket ticket = ticketOrThrow(id);
        Instant now = clock.instant();
        if (status != null && !status.isBlank()) {
            SupportTicket.Status next = parse(SupportTicket.Status.class, status, "status");
            ticket.changeStatus(next, now);
            events.save(new SupportTicketEvent(id, "Status set to " + next.name(), actor(performedBy), now));
        }
        if (priority != null && !priority.isBlank()) {
            SupportTicket.Priority next = parse(SupportTicket.Priority.class, priority, "priority");
            ticket.changePriority(next, now);
            events.save(new SupportTicketEvent(id, "Priority set to " + next.name(), actor(performedBy), now));
        }
        return ticketDetail(id);
    }

    private void record(UUID bookingId, String type, String note, String performedBy) {
        interventions.save(new BookingIntervention(bookingId, type, note, actor(performedBy), clock.instant()));
    }

    private List<InterventionDto> interventionsFor(UUID bookingId) {
        return interventions.findByBookingIdOrderByIdAsc(bookingId).stream().map(InterventionDto::from).toList();
    }

    private Booking bookingOrThrow(UUID id) {
        return bookings.findById(id).orElseThrow(() -> ApiException.notFound("Booking not found"));
    }

    private SupportTicket ticketOrThrow(UUID id) {
        return tickets.findById(id).orElseThrow(() -> ApiException.notFound("Ticket not found"));
    }

    private static <E extends Enum<E>> E parse(Class<E> type, String value, String field) {
        try {
            return Enum.valueOf(type, value.trim().toUpperCase());
        } catch (IllegalArgumentException ex) {
            throw ApiException.badRequest("Unknown " + field + ": " + value);
        }
    }

    private static String cleanNote(String note, String fallback) {
        return note == null || note.isBlank() ? fallback : note.trim();
    }

    private static String actor(String performedBy) {
        return performedBy == null || performedBy.isBlank() ? "Support" : performedBy.trim();
    }
}
