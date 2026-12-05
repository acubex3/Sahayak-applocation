package com.sahayak.booking.web.dto;

import com.sahayak.booking.domain.PartnerBlock;
import com.sahayak.booking.domain.PartnerWorkingHours;
import jakarta.validation.Valid;
import jakarta.validation.constraints.DecimalMax;
import jakarta.validation.constraints.DecimalMin;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

import java.time.Instant;
import java.time.LocalDate;
import java.util.List;
import java.util.UUID;

public final class AvailabilityDtos {

    private AvailabilityDtos() {
    }

    /** Minutes are counted from local midnight. weekday: 1 = Monday .. 7 = Sunday. */
    public record WorkingHoursDto(
            @Min(1) @Max(7) int weekday,
            boolean isWorking,
            @Min(0) @Max(1439) int startMinute,
            @Min(1) @Max(1440) int endMinute,
            @Min(0) @Max(1440) Integer breakStartMinute,
            @Min(0) @Max(1440) Integer breakEndMinute,
            @Min(5) @Max(480) int slotDurationMinutes,
            @Min(0) @Max(240) int bufferMinutes) {

        public static WorkingHoursDto from(PartnerWorkingHours h) {
            return new WorkingHoursDto(h.getWeekday(), h.isWorking(), h.getStartMinute(), h.getEndMinute(),
                    h.getBreakStartMinute(), h.getBreakEndMinute(), h.getSlotDurationMinutes(),
                    h.getBufferMinutes());
        }
    }

    public record ReplaceWorkingHoursRequest(@NotNull @Size(min = 7, max = 7) List<@Valid WorkingHoursDto> days) {
    }

    public record BlockDto(UUID id, LocalDate date, Integer startMinute, Integer endMinute, String reason) {

        public static BlockDto from(PartnerBlock b) {
            return new BlockDto(b.getId(), b.getBlockDate(), b.getStartMinute(), b.getEndMinute(), b.getReason());
        }
    }

    public record CreateBlockRequest(
            @NotNull LocalDate date,
            @Min(0) @Max(1439) Integer startMinute,
            @Min(1) @Max(1440) Integer endMinute,
            @Size(max = 160) String reason) {
    }

    public record AvailabilityDto(String sahayakId, List<WorkingHoursDto> workingHours, List<BlockDto> blocks) {
    }

    public record LocationUpdateRequest(
            @NotNull @DecimalMin("-90") @DecimalMax("90") Double lat,
            @NotNull @DecimalMin("-180") @DecimalMax("180") Double lng,
            @Min(0) @Max(480) Integer etaMinutes) {
    }

    public record LocationDto(double lat, double lng, Integer etaMinutes, Instant updatedAt) {
    }
}
