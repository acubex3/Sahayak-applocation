package com.sahayak.booking.web;

import com.sahayak.booking.security.AuthUser;
import com.sahayak.booking.service.BookingService;
import com.sahayak.booking.web.dto.AvailabilityDtos.LocationDto;
import com.sahayak.booking.web.dto.AvailabilityDtos.LocationUpdateRequest;
import com.sahayak.booking.web.dto.BookingDtos.BookingDto;
import com.sahayak.booking.web.dto.BookingDtos.AcceptBookingRequest;
import com.sahayak.booking.web.dto.BookingDtos.AcceptPriceOfferRequest;
import com.sahayak.booking.web.dto.BookingDtos.CompletionRequest;
import com.sahayak.booking.web.dto.BookingDtos.CancellationDecisionRequest;
import com.sahayak.booking.web.dto.BookingDtos.CancellationRequest;
import com.sahayak.booking.web.dto.BookingDtos.CreateBookingRequest;
import com.sahayak.booking.web.dto.BookingDtos.DeclineRequest;
import com.sahayak.booking.web.dto.BookingDtos.OtpDto;
import com.sahayak.booking.web.dto.BookingDtos.OtpRequest;
import com.sahayak.booking.web.dto.BookingDtos.PageDto;
import com.sahayak.booking.web.dto.BookingDtos.PriceOfferRequest;
import com.sahayak.booking.web.dto.BookingDtos.RatingRequest;
import com.sahayak.booking.web.dto.BookingDtos.RescheduleRequest;
import com.sahayak.booking.web.dto.BookingDtos.TravelRequest;
import com.sahayak.common.api.ApiResponse;
import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

import java.util.UUID;

@RestController
@RequestMapping("/api/v1/bookings")
public class BookingController {

    private static final int MAX_LIMIT = 50;

    private final BookingService service;

    public BookingController(BookingService service) {
        this.service = service;
    }

    @PostMapping
    @ResponseStatus(HttpStatus.CREATED)
    public ApiResponse<BookingDto> create(@AuthenticationPrincipal AuthUser user,
                                          @Valid @RequestBody CreateBookingRequest request) {
        return ApiResponse.ok(service.create(user, request));
    }

    @GetMapping
    public ApiResponse<PageDto<BookingDto>> list(@AuthenticationPrincipal AuthUser user,
                                                 @RequestParam(defaultValue = "1") int page,
                                                 @RequestParam(defaultValue = "20") int limit) {
        return ApiResponse.ok(service.list(user, Math.max(1, page), Math.min(Math.max(1, limit), MAX_LIMIT)));
    }

    @GetMapping("/{id}")
    public ApiResponse<BookingDto> get(@AuthenticationPrincipal AuthUser user, @PathVariable UUID id) {
        return ApiResponse.ok(service.get(user, id));
    }

    @GetMapping(value = "/{id}/invoice", produces = "application/pdf")
    public org.springframework.http.ResponseEntity<byte[]> invoice(@AuthenticationPrincipal AuthUser user,
                                                                    @PathVariable UUID id) {
        return org.springframework.http.ResponseEntity.ok()
                .header("Content-Disposition", "inline; filename=\"SAHAYAK-invoice.pdf\"")
                .header("Cache-Control", "private, no-store")
                .body(service.invoice(user, id));
    }

    @PostMapping("/{id}/accept")
    public ApiResponse<BookingDto> accept(@AuthenticationPrincipal AuthUser user, @PathVariable UUID id,
                                          @Valid @RequestBody(required = false) AcceptBookingRequest request) {
        return ApiResponse.ok(service.accept(user, id, request == null ? null : request.version(),
                request == null ? null : request.sahayakPhone()));
    }

    @PostMapping("/{id}/rating")
    public ApiResponse<BookingDto> rate(@AuthenticationPrincipal AuthUser user, @PathVariable UUID id,
                                        @Valid @RequestBody RatingRequest request) {
        return ApiResponse.ok(service.rate(user, id, request.rating(), request.review()));
    }

    @PostMapping("/{id}/offers")
    public ApiResponse<BookingDto> proposePrice(@AuthenticationPrincipal AuthUser user, @PathVariable UUID id,
                                                @Valid @RequestBody PriceOfferRequest request) {
        return ApiResponse.ok(service.proposePrice(user, id, request.amount(), request.version()));
    }

    @PostMapping("/{id}/offers/accept")
    public ApiResponse<BookingDto> agreePrice(@AuthenticationPrincipal AuthUser user, @PathVariable UUID id,
                                              @Valid @RequestBody AcceptPriceOfferRequest request) {
        return ApiResponse.ok(service.agreePrice(user, id, request.offerId()));
    }

    @PostMapping("/{id}/decline")
    public ApiResponse<BookingDto> decline(@AuthenticationPrincipal AuthUser user, @PathVariable UUID id,
                                           @Valid @RequestBody(required = false) DeclineRequest request) {
        return ApiResponse.ok(service.decline(user, id, request == null ? null : request.reason()));
    }

    @PostMapping("/{id}/cancel")
    public ApiResponse<BookingDto> cancel(@AuthenticationPrincipal AuthUser user, @PathVariable UUID id,
                                          @Valid @RequestBody(required = false) CancellationRequest request) {
        return ApiResponse.ok(service.cancel(user, id, request == null ? null : request.reason()));
    }

    @PostMapping("/{id}/cancellation/decision")
    public ApiResponse<BookingDto> cancellationDecision(@AuthenticationPrincipal AuthUser user,
                                                         @PathVariable UUID id,
                                                         @Valid @RequestBody CancellationDecisionRequest request) {
        return ApiResponse.ok(service.respondToCancellation(user, id,
                request.approved(), request.note()));
    }

    @PutMapping("/{id}/reschedule")
    public ApiResponse<BookingDto> reschedule(@AuthenticationPrincipal AuthUser user, @PathVariable UUID id,
                                              @Valid @RequestBody RescheduleRequest request) {
        return ApiResponse.ok(service.reschedule(user, id, request.scheduledAt()));
    }

    @PostMapping("/{id}/travel")
    public ApiResponse<BookingDto> travel(@AuthenticationPrincipal AuthUser user, @PathVariable UUID id,
                                          @Valid @RequestBody TravelRequest request) {
        return ApiResponse.ok(service.travel(user, id, request.etaMinutes()));
    }

    @PostMapping("/{id}/arrive")
    public ApiResponse<BookingDto> arrive(@AuthenticationPrincipal AuthUser user, @PathVariable UUID id) {
        return ApiResponse.ok(service.arrive(user, id));
    }

    @GetMapping("/{id}/otp/start")
    public ApiResponse<OtpDto> startOtp(@AuthenticationPrincipal AuthUser user, @PathVariable UUID id) {
        return ApiResponse.ok(service.startOtp(user, id));
    }

    @PostMapping("/{id}/otp/regenerate")
    public ApiResponse<OtpDto> regenerateOtp(@AuthenticationPrincipal AuthUser user, @PathVariable UUID id) {
        return ApiResponse.ok(service.regenerateOtp(user, id));
    }

    @PostMapping("/{id}/otp/start/verify")
    public ApiResponse<BookingDto> verifyStartOtp(@AuthenticationPrincipal AuthUser user, @PathVariable UUID id,
                                                  @Valid @RequestBody OtpRequest request) {
        return ApiResponse.ok(service.verifyStartOtp(user, id, request.code()));
    }

    @PostMapping("/{id}/completion")
    public ApiResponse<BookingDto> submitCompletion(@AuthenticationPrincipal AuthUser user, @PathVariable UUID id,
                                                    @Valid @RequestBody CompletionRequest request) {
        return ApiResponse.ok(service.submitCompletion(user, id, request));
    }

    @GetMapping("/{id}/otp/completion")
    public ApiResponse<OtpDto> completionOtp(@AuthenticationPrincipal AuthUser user, @PathVariable UUID id) {
        return ApiResponse.ok(service.completionOtp(user, id));
    }

    @PostMapping("/{id}/otp/completion/verify")
    public ApiResponse<BookingDto> verifyCompletionOtp(@AuthenticationPrincipal AuthUser user, @PathVariable UUID id,
                                                       @Valid @RequestBody OtpRequest request) {
        return ApiResponse.ok(service.verifyCompletionOtp(user, id, request.code()));
    }

    @PutMapping("/{id}/location")
    public ApiResponse<LocationDto> shareLocation(@AuthenticationPrincipal AuthUser user, @PathVariable UUID id,
                                                  @Valid @RequestBody LocationUpdateRequest request) {
        return ApiResponse.ok(service.shareLocation(user, id, request));
    }

    @GetMapping("/{id}/location")
    public ApiResponse<LocationDto> location(@AuthenticationPrincipal AuthUser user, @PathVariable UUID id) {
        return ApiResponse.ok(service.currentLocation(user, id));
    }
}
