package com.sahayak.booking.service;

import com.sahayak.booking.client.NotificationClient.Kind;
import com.sahayak.booking.domain.Booking;
import com.sahayak.booking.domain.BookingStatus;
import com.sahayak.booking.domain.PartnerBlock;
import com.sahayak.booking.domain.PartnerLink;
import com.sahayak.booking.domain.PartnerWorkingHours;
import com.sahayak.booking.repository.BookingRepository;
import com.sahayak.booking.repository.PartnerBlockRepository;
import com.sahayak.booking.repository.PartnerLinkRepository;
import com.sahayak.booking.repository.PartnerWorkingHoursRepository;
import com.sahayak.booking.security.AuthUser;
import com.sahayak.booking.web.dto.AvailabilityDtos.AvailabilityDto;
import com.sahayak.booking.web.dto.AvailabilityDtos.BlockDto;
import com.sahayak.booking.web.dto.AvailabilityDtos.CreateBlockRequest;
import com.sahayak.booking.web.dto.AvailabilityDtos.ReplaceWorkingHoursRequest;
import com.sahayak.booking.web.dto.AvailabilityDtos.WorkingHoursDto;
import com.sahayak.common.error.ApiException;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Clock;
import java.time.Instant;
import java.time.LocalDate;
import java.time.ZoneId;
import java.util.Comparator;
import java.util.EnumSet;
import java.util.HashMap;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Optional;
import java.util.Set;
import java.util.UUID;

@Service
public class AvailabilityService {

    private static final ZoneId IST = ZoneId.of("Asia/Kolkata");
    private static final int DAY_END = 1440;
    private static final int BLOCK_HORIZON_YEARS = 5;

    private final PartnerLinkRepository partnerLinks;
    private final PartnerWorkingHoursRepository workingHours;
    private final PartnerBlockRepository blocks;
    private final BookingRepository bookings;
    private final OutboxService outbox;
    private final Clock clock;

    public AvailabilityService(PartnerLinkRepository partnerLinks, PartnerWorkingHoursRepository workingHours,
                               PartnerBlockRepository blocks, BookingRepository bookings,
                               OutboxService outbox, Clock clock) {
        this.partnerLinks = partnerLinks;
        this.workingHours = workingHours;
        this.blocks = blocks;
        this.bookings = bookings;
        this.outbox = outbox;
        this.clock = clock;
    }

    @Transactional
    public AvailabilityDto forPartner(AuthUser user) {
        requirePartner(user);
        return forSahayak(linkedSahayakId(user));
    }

    /** Working hours and upcoming blocks for any sahayak. Seeds the default week on first read. */
    @Transactional
    public AvailabilityDto forSahayak(String sahayakId) {
        List<PartnerWorkingHours> hours = workingHours.findBySahayakIdOrderByWeekdayAsc(sahayakId);
        if (hours.isEmpty()) {
            hours = seedDefaultWeek(sahayakId);
        }
        LocalDate today = LocalDate.now(clock.withZone(IST));
        List<BlockDto> upcoming = blocks
                .findBySahayakIdAndBlockDateBetween(sahayakId, today, today.plusYears(BLOCK_HORIZON_YEARS))
                .stream()
                .sorted(Comparator.comparing(PartnerBlock::getBlockDate)
                        .thenComparing(b -> Optional.ofNullable(b.getStartMinute()).orElse(-1)))
                .map(BlockDto::from)
                .toList();
        return new AvailabilityDto(sahayakId,
                hours.stream().map(WorkingHoursDto::from).toList(),
                upcoming);
    }

    @Transactional
    public AvailabilityDto replaceWorkingHours(AuthUser user, ReplaceWorkingHoursRequest request) {
        requirePartner(user);
        String sahayakId = linkedSahayakId(user);
        validateWeek(request.days());

        Map<Integer, PartnerWorkingHours> existing = new HashMap<>();
        for (PartnerWorkingHours row : workingHours.findBySahayakIdOrderByWeekdayAsc(sahayakId)) {
            existing.put(row.getWeekday(), row);
        }
        for (WorkingHoursDto day : request.days()) {
            PartnerWorkingHours row = existing.get(day.weekday());
            if (row == null) {
                workingHours.save(toEntity(sahayakId, day));
            } else {
                row.update(day.isWorking(), day.startMinute(), day.endMinute(), day.breakStartMinute(),
                        day.breakEndMinute(), day.slotDurationMinutes(), day.bufferMinutes());
            }
        }
        return forSahayak(sahayakId);
    }

    @Transactional
    public BlockDto addBlock(AuthUser user, CreateBlockRequest request) {
        requirePartner(user);
        String sahayakId = linkedSahayakId(user);
        LocalDate today = LocalDate.now(clock.withZone(IST));
        if (request.date().isBefore(today)) {
            throw ApiException.badRequest("A block cannot be set for a past date");
        }
        if ((request.startMinute() == null) != (request.endMinute() == null)) {
            throw ApiException.badRequest("Provide both a start and an end time, or neither for a full day");
        }
        if (request.startMinute() != null && request.endMinute() <= request.startMinute()) {
            throw ApiException.badRequest("End time must be after start time");
        }
        boolean holidayAlreadySet = request.startMinute() == null
                && blocks.findBySahayakIdAndBlockDateBetween(sahayakId, request.date(), request.date())
                        .stream().anyMatch(PartnerBlock::isFullDay);
        PartnerBlock block = blocks.save(new PartnerBlock(UUID.randomUUID(), sahayakId, request.date(),
                request.startMinute(), request.endMinute(),
                request.reason() == null ? "" : request.reason().trim(), clock.instant()));
        if (block.isFullDay() && !holidayAlreadySet) {
            notifyBookingsAffectedByHoliday(user, sahayakId, request.date());
        }
        return BlockDto.from(block);
    }

    public void requireBookable(String sahayakId, Instant scheduledAt) {
        LocalDate date = scheduledAt.atZone(IST).toLocalDate();
        boolean holiday = blocks.findBySahayakIdAndBlockDateBetween(sahayakId, date, date)
                .stream().anyMatch(PartnerBlock::isFullDay);
        if (holiday) {
            throw ApiException.conflict("Sahayak is on holiday on this date. Please choose another Sahayak or date.");
        }
    }

    @Transactional
    public void deleteBlock(AuthUser user, UUID id) {
        requirePartner(user);
        PartnerBlock block = blocks.findByIdAndSahayakId(id, linkedSahayakId(user))
                .orElseThrow(() -> ApiException.notFound("Block not found"));
        blocks.delete(block);
    }

    private List<PartnerWorkingHours> seedDefaultWeek(String sahayakId) {
        for (int day = 1; day <= 7; day++) {
            boolean working = day != 7;
            workingHours.save(new PartnerWorkingHours(UUID.randomUUID(), sahayakId, day, working,
                    9 * 60, 19 * 60, 13 * 60, 14 * 60, 60, 15));
        }
        return workingHours.findBySahayakIdOrderByWeekdayAsc(sahayakId);
    }

    private void notifyBookingsAffectedByHoliday(AuthUser user, String sahayakId, LocalDate date) {
        Instant start = date.atStartOfDay(IST).toInstant();
        Instant end = date.plusDays(1).atStartOfDay(IST).toInstant();
        List<Booking> affected = bookings
                .findBySahayakIdAndScheduledAtGreaterThanEqualAndScheduledAtLessThanAndStatusNotIn(
                        sahayakId, start, end,
                        EnumSet.of(BookingStatus.CANCELLED, BookingStatus.DECLINED, BookingStatus.COMPLETED));
        for (Booking booking : affected) {
            String details = booking.getReference() + " on " + date + " remains scheduled.";
            outbox.enqueue(user.id(), Kind.JOB_ALERT, "Holiday conflicts with a booking",
                    "You marked a holiday for " + details + " Please contact the customer to confirm or reschedule.",
                    booking.getId());
            outbox.enqueue(booking.getCustomerId(), Kind.UPDATE, "Sahayak holiday notice",
                    booking.getSahayakName() + " marked " + date
                            + " as a holiday. Your booking has not been cancelled. Please contact the Sahayak to confirm or reschedule.",
                    booking.getId());
        }
    }

    private static PartnerWorkingHours toEntity(String sahayakId, WorkingHoursDto day) {
        return new PartnerWorkingHours(UUID.randomUUID(), sahayakId, day.weekday(), day.isWorking(),
                day.startMinute(), day.endMinute(), day.breakStartMinute(), day.breakEndMinute(),
                day.slotDurationMinutes(), day.bufferMinutes());
    }

    private static void validateWeek(List<WorkingHoursDto> days) {
        Set<Integer> seen = new HashSet<>();
        for (WorkingHoursDto day : days) {
            if (!seen.add(day.weekday())) {
                throw ApiException.badRequest("Each weekday may appear only once");
            }
            if (day.isWorking()) {
                validateWorkingDay(day);
            }
        }
        if (seen.size() != 7) {
            throw ApiException.badRequest("Provide working hours for all seven days");
        }
    }

    private static void validateWorkingDay(WorkingHoursDto day) {
        if (day.endMinute() > DAY_END || day.endMinute() <= day.startMinute()) {
            throw ApiException.badRequest("Closing time must be after opening time on weekday " + day.weekday());
        }
        boolean hasBreakStart = day.breakStartMinute() != null;
        boolean hasBreakEnd = day.breakEndMinute() != null;
        if (hasBreakStart != hasBreakEnd) {
            throw ApiException.badRequest("Provide both break start and break end on weekday " + day.weekday());
        }
        if (hasBreakStart) {
            if (day.breakEndMinute() <= day.breakStartMinute()
                    || day.breakStartMinute() < day.startMinute()
                    || day.breakEndMinute() > day.endMinute()) {
                throw ApiException.badRequest("The break must fall inside working hours on weekday " + day.weekday());
            }
        }
    }

    private String linkedSahayakId(AuthUser user) {
        return partnerLinks.findById(user.id())
                .map(PartnerLink::getSahayakId)
                .filter(id -> id.equals(user.id().toString()))
                .orElseThrow(() -> new ApiException(HttpStatus.CONFLICT,
                        "Link your partner account to a sahayak profile first"));
    }

    private static void requirePartner(AuthUser user) {
        if (!user.isPartner()) {
            throw new ApiException(HttpStatus.FORBIDDEN, "Only partners can do this");
        }
    }
}
