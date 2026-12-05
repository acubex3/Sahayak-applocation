package com.sahayak.booking.web;

import com.sahayak.booking.service.AdminOpsService;
import com.sahayak.booking.web.dto.AdminOpsDtos.AssignRequest;
import com.sahayak.booking.web.dto.AdminOpsDtos.BookingDetailDto;
import com.sahayak.booking.web.dto.AdminOpsDtos.CancelRequest;
import com.sahayak.booking.web.dto.AdminOpsDtos.CreateTicketRequest;
import com.sahayak.booking.web.dto.AdminOpsDtos.InterventionRequest;
import com.sahayak.booking.web.dto.AdminOpsDtos.MessageRequest;
import com.sahayak.booking.web.dto.AdminOpsDtos.RescheduleRequest;
import com.sahayak.booking.web.dto.AdminOpsDtos.StatusRequest;
import com.sahayak.booking.web.dto.AdminOpsDtos.TicketDetailDto;
import com.sahayak.booking.web.dto.AdminOpsDtos.TicketDto;
import com.sahayak.booking.web.dto.BookingDtos.BookingDto;
import com.sahayak.common.api.ApiResponse;
import com.sahayak.common.error.ApiException;
import jakarta.validation.Valid;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestHeader;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.util.List;
import java.util.UUID;

/**
 * Operations API called only by admin-service. Not routed by the gateway; guarded by the X-Internal-Token header.
 */
@RestController
@RequestMapping("/internal/v1/admin")
public class InternalAdminController {

    private static final String HEADER = "X-Internal-Token";

    private final AdminOpsService ops;
    private final String internalToken;

    public InternalAdminController(AdminOpsService ops, @Value("${sahayak.internal.token}") String internalToken) {
        this.ops = ops;
        this.internalToken = internalToken;
    }

    @GetMapping("/bookings")
    public ApiResponse<List<BookingDto>> bookings(@RequestHeader(value = HEADER, required = false) String token) {
        requireInternalToken(token);
        return ApiResponse.ok(ops.listBookings());
    }

    @GetMapping("/bookings/{id}")
    public ApiResponse<BookingDetailDto> booking(@RequestHeader(value = HEADER, required = false) String token,
                                                 @PathVariable UUID id) {
        requireInternalToken(token);
        return ApiResponse.ok(ops.bookingDetail(id));
    }

    @PostMapping("/bookings/{id}/interventions")
    public ApiResponse<BookingDetailDto> intervene(@RequestHeader(value = HEADER, required = false) String token,
                                                   @PathVariable UUID id,
                                                   @Valid @RequestBody InterventionRequest body) {
        requireInternalToken(token);
        return ApiResponse.ok(ops.intervene(id, body.type(), body.note(), body.performedBy()));
    }

    @PostMapping("/bookings/{id}/reschedule")
    public ApiResponse<BookingDetailDto> reschedule(@RequestHeader(value = HEADER, required = false) String token,
                                                    @PathVariable UUID id,
                                                    @Valid @RequestBody RescheduleRequest body) {
        requireInternalToken(token);
        return ApiResponse.ok(ops.reschedule(id, body.scheduledAt(), body.performedBy()));
    }

    @PostMapping("/bookings/{id}/cancel")
    public ApiResponse<BookingDetailDto> cancel(@RequestHeader(value = HEADER, required = false) String token,
                                                @PathVariable UUID id,
                                                @Valid @RequestBody CancelRequest body) {
        requireInternalToken(token);
        return ApiResponse.ok(ops.cancel(id, body.note(), body.performedBy()));
    }

    @GetMapping("/tickets")
    public ApiResponse<List<TicketDto>> tickets(@RequestHeader(value = HEADER, required = false) String token) {
        requireInternalToken(token);
        return ApiResponse.ok(ops.listTickets());
    }

    @PostMapping("/tickets")
    public ApiResponse<TicketDetailDto> createTicket(@RequestHeader(value = HEADER, required = false) String token,
                                                     @Valid @RequestBody CreateTicketRequest body) {
        requireInternalToken(token);
        return ApiResponse.ok(ops.createTicket(body));
    }

    @GetMapping("/tickets/{id}")
    public ApiResponse<TicketDetailDto> ticket(@RequestHeader(value = HEADER, required = false) String token,
                                               @PathVariable UUID id) {
        requireInternalToken(token);
        return ApiResponse.ok(ops.ticketDetail(id));
    }

    @PostMapping("/tickets/{id}/messages")
    public ApiResponse<TicketDetailDto> message(@RequestHeader(value = HEADER, required = false) String token,
                                                @PathVariable UUID id,
                                                @Valid @RequestBody MessageRequest body) {
        requireInternalToken(token);
        return ApiResponse.ok(ops.addMessage(id, body.body(), body.internal(), body.senderName()));
    }

    @PostMapping("/tickets/{id}/assign")
    public ApiResponse<TicketDetailDto> assign(@RequestHeader(value = HEADER, required = false) String token,
                                               @PathVariable UUID id,
                                               @Valid @RequestBody AssignRequest body) {
        requireInternalToken(token);
        return ApiResponse.ok(ops.assign(id, body.staffName(), body.performedBy()));
    }

    @PostMapping("/tickets/{id}/status")
    public ApiResponse<TicketDetailDto> status(@RequestHeader(value = HEADER, required = false) String token,
                                               @PathVariable UUID id,
                                               @Valid @RequestBody StatusRequest body) {
        requireInternalToken(token);
        return ApiResponse.ok(ops.updateStatus(id, body.status(), body.priority(), body.performedBy()));
    }

    private void requireInternalToken(String provided) {
        if (internalToken == null || internalToken.isBlank() || provided == null
                || !MessageDigest.isEqual(
                        internalToken.getBytes(StandardCharsets.UTF_8),
                        provided.getBytes(StandardCharsets.UTF_8))) {
            throw ApiException.unauthorized("Invalid internal token");
        }
    }
}
