package com.sahayak.booking.web;

import com.sahayak.booking.domain.BookingStatus;
import com.sahayak.booking.repository.BookingRepository;
import com.sahayak.common.api.ApiResponse;
import com.sahayak.common.error.ApiException;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestHeader;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.util.EnumSet;
import java.util.Map;
import java.util.Set;

/**
 * Called only by admin-service for dashboard counts. Not routed by the gateway; guarded by the X-Internal-Token header.
 */
@RestController
@RequestMapping("/internal/v1/bookings")
public class InternalBookingController {

    private static final String HEADER = "X-Internal-Token";
    private static final Set<BookingStatus> ACTIVE = EnumSet.of(
            BookingStatus.ACCEPTED,
            BookingStatus.ON_THE_WAY,
            BookingStatus.ARRIVED,
            BookingStatus.START_OTP_VERIFIED,
            BookingStatus.IN_PROGRESS,
            BookingStatus.COMPLETION_SUBMITTED,
            BookingStatus.COMPLETION_OTP_VERIFIED);

    public record BookingSummary(long total, long active, long completed, long cancelled) {
    }

    private final BookingRepository bookings;
    private final String internalToken;

    public InternalBookingController(BookingRepository bookings,
                                     @Value("${sahayak.internal.token}") String internalToken) {
        this.bookings = bookings;
        this.internalToken = internalToken;
    }

    @GetMapping("/summary")
    public ApiResponse<BookingSummary> summary(@RequestHeader(value = HEADER, required = false) String token) {
        requireInternalToken(token);
        Map<BookingStatus, Long> byStatus = new java.util.EnumMap<>(BookingStatus.class);
        long total = 0;
        for (Object[] row : bookings.countGroupedByStatus()) {
            BookingStatus status = (BookingStatus) row[0];
            long count = ((Number) row[1]).longValue();
            byStatus.merge(status, count, Long::sum);
            total += count;
        }
        long active = ACTIVE.stream().mapToLong(s -> byStatus.getOrDefault(s, 0L)).sum();
        return ApiResponse.ok(new BookingSummary(
                total,
                active,
                byStatus.getOrDefault(BookingStatus.COMPLETED, 0L),
                byStatus.getOrDefault(BookingStatus.CANCELLED, 0L)));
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
