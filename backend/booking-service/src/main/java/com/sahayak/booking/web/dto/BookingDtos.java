package com.sahayak.booking.web.dto;

import com.sahayak.booking.domain.Booking;
import com.sahayak.booking.domain.BookingEvent;
import com.sahayak.booking.domain.BookingStatus;
import com.sahayak.booking.domain.MaterialLine;
import com.sahayak.booking.domain.PartnerLink;
import jakarta.validation.Valid;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;
import org.springframework.data.domain.Page;

import java.time.Instant;
import java.util.List;
import java.util.UUID;

public final class BookingDtos {

    private BookingDtos() {
    }

    public record CreateBookingRequest(
            @NotBlank @Size(max = 120) String customerName,
            @NotBlank @Size(max = 64) String sahayakId,
            @NotBlank @Size(max = 160) String service,
            @Size(max = 1000) String requirements,
            @NotBlank @Size(max = 255) String address,
            @NotNull Instant scheduledAt,
            boolean urgent,
            boolean priceAgreementEnabled,
            @Min(0) @Max(50000) Integer expectedServiceAmount,
            @Pattern(regexp = "[6-9]\\d{9}") String customerPhone) {

        public CreateBookingRequest(String sahayakId, String customerName, String service, String requirements,
                                    String address, Instant scheduledAt, boolean urgent,
                                    boolean priceAgreementEnabled, Integer expectedServiceAmount) {
            this(sahayakId, customerName, service, requirements, address, scheduledAt, urgent,
                    priceAgreementEnabled, expectedServiceAmount, null);
        }
    }

    public record PriceOfferRequest(@NotNull @Min(0) @Max(50000) Integer amount, @NotNull Long version) {
    }

    public record AcceptPriceOfferRequest(@NotNull UUID offerId) {
    }

    public record AcceptBookingRequest(@NotNull Long version,
                                       @Pattern(regexp = "[6-9]\\d{9}") String sahayakPhone) {
    }

    public record RatingRequest(@Min(1) @Max(5) int rating, @Size(max = 500) String review) {
    }

    public record RescheduleRequest(@NotNull Instant scheduledAt) {
    }

    public record DeclineRequest(@Size(max = 255) String reason) {
    }

    public record CancellationRequest(@Size(max = 500) String reason) {
    }

    public record CancellationDecisionRequest(@NotNull Boolean approved, @Size(max = 500) String note) {
    }

    public record TravelRequest(@Min(1) @Max(180) int etaMinutes) {
    }

    public record OtpRequest(@NotBlank @Pattern(regexp = "\\d{4}") String code) {
    }

    public record LineItemDto(@NotBlank @Size(max = 120) String name, @Min(1) int amount) {

        static LineItemDto from(MaterialLine line) {
            return new LineItemDto(line.getName(), line.getAmount());
        }
    }

    public record CompletionRequest(
            @NotBlank @Size(max = 1000) String workDescription,
            @Min(0) int serviceAmount,
            List<@NotNull @Valid LineItemDto> materials,
            @Size(max = 1000) String additionalWork,
            @Min(0) int additionalCharges) {
    }

    public record PartnerLinkRequest(@NotBlank @Size(max = 64) String sahayakId) {
    }

    public record PartnerLinkDto(String sahayakId, Instant linkedAt) {

        public static PartnerLinkDto from(PartnerLink link) {
            return new PartnerLinkDto(link.getSahayakId(), link.getLinkedAt());
        }
    }

    public record OtpDto(String code, Instant expiresAt) {
    }

    public record StatusEventDto(BookingStatus status, String note, Instant occurredAt) {

        static StatusEventDto from(BookingEvent event) {
            return new StatusEventDto(event.getStatus(), event.getNote(), event.getOccurredAt());
        }
    }

    public record CompletionDto(
            String workDescription,
            int serviceAmount,
            List<LineItemDto> materials,
            String additionalWork,
            int additionalCharges,
            Instant submittedAt) {

        static CompletionDto from(Booking booking) {
            return new CompletionDto(
                    booking.getCompletionWorkDescription(),
                    booking.getCompletionServiceAmount(),
                    booking.getMaterials().stream().map(LineItemDto::from).toList(),
                    booking.getCompletionAdditionalWork(),
                    booking.getCompletionAdditionalCharges(),
                    booking.getCompletionSubmittedAt());
        }
    }

    public record BookingDto(
            UUID id,
            String reference,
            UUID customerId,
            String customerName,
            String sahayakId,
            String sahayakName,
            String sahayakTitle,
            String categoryName,
            String service,
            String requirements,
            String address,
            Instant scheduledAt,
            int baseAmount,
            boolean priceAgreementEnabled,
            UUID offerId,
            Integer offerAmount,
            String offerBy,
            BookingStatus status,
            Instant createdAt,
            boolean urgent,
            Integer etaMinutes,
            Instant acceptedAt,
            Instant startedAt,
            Instant completedAt,
            String declineReason,
            CompletionDto completion,
            List<StatusEventDto> history,
            long version,
            String customerPhone,
            String sahayakPhone,
            Integer rating,
            String review,
            String paymentStatus,
            boolean addressMasked,
            String cancellationRequestStatus,
            String cancellationReason,
            Instant cancellationRequestedAt,
            String cancellationResponseNote,
            boolean clientFreeBookingAccessUsed) {

        public static BookingDto from(Booking b) {
            return from(b, false, Instant.now());
        }

        public static BookingDto from(Booking b, boolean maskAddress) {
            return from(b, maskAddress, Instant.now());
        }

        public static BookingDto from(Booking b, boolean maskAddress, Instant now) {
            boolean contact = b.contactVisible(now);
            return new BookingDto(
                    b.getId(),
                    b.getReference(),
                    b.getCustomerId(),
                    maskAddress ? firstName(b.getCustomerName()) : b.getCustomerName(),
                    b.getSahayakId(),
                    b.getSahayakName(),
                    b.getSahayakTitle(),
                    b.getCategoryName(),
                    b.getService(),
                    b.getRequirements(),
                    maskAddress ? "Approximate location" : b.getAddress(),
                    b.getScheduledAt(),
                    b.getBaseAmount(),
                    b.isPriceAgreementEnabled(),
                    b.getOfferId(),
                    b.getOfferAmount(),
                    b.getOfferBy(),
                    b.getStatus(),
                    b.getCreatedAt(),
                    b.isUrgent(),
                    b.getEtaMinutes(),
                    b.getAcceptedAt(),
                    b.getStartedAt(),
                    b.getCompletedAt(),
                    b.getDeclineReason(),
                    b.getCompletionSubmittedAt() == null ? null : CompletionDto.from(b),
                    b.getEvents().stream().map(StatusEventDto::from).toList(),
                    b.getVersion(),
                    contact ? b.getCustomerPhone() : null,
                    contact ? b.getSahayakPhone() : null,
                    b.getRating(),
                    b.getReviewText(),
                    b.getPaymentStatus().name(),
                    maskAddress,
                    b.getCancellationRequestStatus().name(),
                    b.getCancellationReason(),
                    b.getCancellationRequestedAt(),
                    b.getCancellationResponseNote(),
                    b.isClientFreeBookingAccessUsed());
        }

        private static String firstName(String name) {
            String trimmed = name == null ? "" : name.trim();
            int space = trimmed.indexOf(' ');
            return space < 0 ? trimmed : trimmed.substring(0, space);
        }
    }

    public record PageDto<T>(List<T> items, int page, int limit, long total, boolean hasMore) {

        public static <T> PageDto<T> from(Page<T> result, int page, int limit) {
            return new PageDto<>(result.getContent(), page, limit, result.getTotalElements(), result.hasNext());
        }
    }
}
