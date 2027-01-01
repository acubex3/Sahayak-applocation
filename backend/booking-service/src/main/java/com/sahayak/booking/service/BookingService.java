package com.sahayak.booking.service;

import com.sahayak.booking.client.CatalogueClient;
import com.sahayak.booking.client.CatalogueClient.Rate;
import com.sahayak.booking.client.CatalogueClient.SahayakDetail;
import com.sahayak.booking.client.NotificationClient.Kind;
import com.sahayak.booking.config.BookingProperties;
import com.sahayak.booking.domain.Booking;
import com.sahayak.booking.domain.BookingPaymentStatus;
import com.sahayak.booking.domain.Booking.OtpKind;
import com.sahayak.booking.domain.BookingLocation;
import com.sahayak.booking.domain.BookingStatus;
import com.sahayak.booking.domain.MaterialLine;
import com.sahayak.booking.domain.PartnerLink;
import com.sahayak.booking.repository.BookingLocationRepository;
import com.sahayak.booking.repository.BookingRepository;
import com.sahayak.booking.repository.PartnerLinkRepository;
import com.sahayak.booking.repository.PartnerBlockRepository;
import com.sahayak.booking.repository.PartnerWorkingHoursRepository;
import com.sahayak.booking.domain.PartnerBlock;
import com.sahayak.booking.domain.PartnerWorkingHours;
import com.sahayak.booking.security.AuthUser;
import com.sahayak.booking.web.dto.AvailabilityDtos.LocationDto;
import com.sahayak.booking.web.dto.AvailabilityDtos.LocationUpdateRequest;
import com.sahayak.booking.web.dto.BookingDtos.BookingDto;
import com.sahayak.booking.web.dto.BookingDtos.CompletionRequest;
import com.sahayak.booking.web.dto.BookingDtos.CreateBookingRequest;
import com.sahayak.booking.web.dto.BookingDtos.LineItemDto;
import com.sahayak.booking.web.dto.BookingDtos.OtpDto;
import com.sahayak.booking.web.dto.BookingDtos.PageDto;
import com.sahayak.booking.web.dto.BookingDtos.PartnerLinkDto;
import com.sahayak.common.error.ApiException;
import lombok.extern.slf4j.Slf4j;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Pageable;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.security.SecureRandom;
import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import java.time.LocalDate;
import java.time.ZoneId;
import java.time.ZoneOffset;
import java.util.EnumSet;
import java.util.List;
import java.util.Optional;
import java.util.Set;
import java.util.UUID;

import static com.sahayak.booking.domain.Booking.OtpKind.COMPLETION;
import static com.sahayak.booking.domain.Booking.OtpKind.START;
import static com.sahayak.booking.domain.BookingStatus.ACCEPTED;
import static com.sahayak.booking.domain.BookingStatus.ARRIVED;
import static com.sahayak.booking.domain.BookingStatus.CANCELLED;
import static com.sahayak.booking.domain.BookingStatus.COMPLETED;
import static com.sahayak.booking.domain.BookingStatus.COMPLETION_OTP_VERIFIED;
import static com.sahayak.booking.domain.BookingStatus.COMPLETION_SUBMITTED;
import static com.sahayak.booking.domain.BookingStatus.DECLINED;
import static com.sahayak.booking.domain.BookingStatus.IN_PROGRESS;
import static com.sahayak.booking.domain.BookingStatus.ON_THE_WAY;
import static com.sahayak.booking.domain.BookingStatus.PENDING;
import static com.sahayak.booking.domain.BookingStatus.START_OTP_VERIFIED;
import static com.sahayak.booking.client.NotificationClient.Kind.BOOKING;
import static com.sahayak.booking.client.NotificationClient.Kind.JOB_ALERT;
import static com.sahayak.booking.client.NotificationClient.Kind.UPDATE;

@Slf4j
@Service
@Transactional
public class BookingService {

    private static final Duration SCHEDULE_GRACE = Duration.ofMinutes(5);
    private static final Duration RESCHEDULE_LEAD = Duration.ofMinutes(15);
    private static final Duration SLOT_SPACING = Duration.ofMinutes(60);
    private static final Duration OTP_LIFETIME = Duration.ofMinutes(15);
    private static final int MIN_ADDRESS = 5;
    private static final ZoneId IST = ZoneId.of("Asia/Kolkata");
    private static final int MAX_COMPLETION_TOTAL = 50_000;
    private static final Set<BookingStatus> SLOT_EXCLUDED = EnumSet.of(DECLINED, CANCELLED);

    private final BookingRepository bookings;
    private final PartnerLinkRepository partnerLinks;
    private final CatalogueClient catalogue;
    private final OutboxService outbox;
    private final BookingProperties properties;
    private final Clock clock;
    private final BookingLocationRepository locations;
    private final PartnerAccessService access;
    private final UserAccessService userAccess;
    private final SubscriptionExpiryFollowUpScheduler expiryFollowUps;
    private final PaymentService payments;
    private final PartnerWorkingHoursRepository workingHours;
    private final PartnerBlockRepository blocks;
    private final SecureRandom random = new SecureRandom();

    public BookingService(BookingRepository bookings, PartnerLinkRepository partnerLinks,
                          CatalogueClient catalogue, OutboxService outbox,
                          BookingProperties properties, Clock clock, BookingLocationRepository locations,
                          PartnerAccessService access, UserAccessService userAccess,
                          SubscriptionExpiryFollowUpScheduler expiryFollowUps,
                          PaymentService payments,
                          PartnerWorkingHoursRepository workingHours,
                          PartnerBlockRepository blocks) {
        this.bookings = bookings;
        this.partnerLinks = partnerLinks;
        this.catalogue = catalogue;
        this.outbox = outbox;
        this.properties = properties;
        this.clock = clock;
        this.locations = locations;
        this.access = access;
        this.userAccess = userAccess;
        this.expiryFollowUps = expiryFollowUps;
        this.payments = payments;
        this.workingHours = workingHours;
        this.blocks = blocks;
    }

    public BookingDto create(AuthUser user, CreateBookingRequest req) {
        requireCustomer(user);
        if (!req.priceAgreementEnabled()) {
            throw ApiException.badRequest("Please update the app to book with agreed service pricing");
        }
        if (req.expectedServiceAmount() == null) {
            throw ApiException.badRequest("Please update the app to confirm the service price");
        }
        Instant now = clock.instant();
        String requirements = req.requirements() == null ? "" : req.requirements().trim();
        String address = req.address().trim();
        String service = req.service().trim();
        if (address.length() < MIN_ADDRESS) {
            throw ApiException.badRequest("Address must be at least 5 characters");
        }
        if (req.scheduledAt().isBefore(now.minus(SCHEDULE_GRACE))) {
            throw ApiException.badRequest("Scheduled time is in the past");
        }
        validateAvailability(req.sahayakId(), req.scheduledAt(), null);

        SahayakDetail detail = catalogue.findSahayak(req.sahayakId())
                .orElseThrow(() -> ApiException.notFound("Sahayak not found"));
        Rate rate = detail.rates().stream()
                .filter(r -> r.title().equalsIgnoreCase(service))
                .findFirst()
                .orElseThrow(() -> ApiException.badRequest("This sahayak does not offer that service"));
        if (rate.price() != req.expectedServiceAmount()) {
            throw ApiException.conflict("The service price has changed. Refresh and review the current price");
        }
        String categoryName = catalogue.categoryName(detail.summary().categoryId())
                .orElse(detail.summary().categoryId());

        if (bookings.existsByCustomerIdAndSahayakIdAndStatusAndScheduledAt(
                user.id(), req.sahayakId(), PENDING, req.scheduledAt())) {
            throw ApiException.conflict("You already have a pending booking with this sahayak at that time");
        }

        Booking booking = Booking.request(nextReference(now), user.id(), req.customerName().trim(),
                req.sahayakId(), detail.summary().name(), detail.summary().title(), categoryName,
                rate.title(), requirements, address, req.scheduledAt(), rate.price(), req.urgent(), now);
        booking.enablePriceAgreement();
        booking.attachCustomerPhone(req.customerPhone());
        booking.setPaymentStatus(bookingPaymentStatus());
        bookings.save(booking);
        notifyPartner(booking, JOB_ALERT, "New booking request",
                booking.getReference() + " for " + booking.getService() + " is waiting for your response");
        return toDto(booking, user);
    }

    private BookingPaymentStatus bookingPaymentStatus() {
        return BookingPaymentStatus.PAY_AFTER_SERVICE;
    }

    @Transactional(readOnly = true)
    public PageDto<BookingDto> list(AuthUser user, int page, int limit) {
        Pageable pageable = PageRequest.of(page - 1, limit);
        Page<Booking> result;
        if (user.isCustomer()) {
            result = bookings.findByCustomerIdOrderByCreatedAtDesc(user.id(), pageable);
        } else {
            Optional<String> sahayakId = linkedSahayakId(user);
            result = sahayakId.isEmpty()
                    ? Page.empty(pageable)
                    : bookings.findBySahayakIdOrderByScheduledAtDesc(sahayakId.get(), pageable);
        }
        return PageDto.from(result.map(booking -> toDto(booking, user)), page, limit);
    }

    @Transactional(readOnly = true)
    public BookingDto get(AuthUser user, UUID id) {
        Booking booking = bookingOrThrow(id);
        if (user.isPartner()) {
            boolean assigned = linkedSahayakId(user)
                    .filter(booking.getSahayakId()::equals)
                    .isPresent();
            if (!assigned) {
                throw new ApiException(HttpStatus.FORBIDDEN, "Booking is not assigned to this Sahayak");
            }
        } else if (!user.isCustomer() || !booking.isOwnedBy(user.id())) {
            throw ApiException.notFound("Booking not found");
        }
        return toDto(booking, user);
    }

    public byte[] invoice(AuthUser user, UUID id) {
        return invoices.render(visible(user, id));
    }

    @org.springframework.beans.factory.annotation.Autowired
    private InvoiceService invoices;

    public BookingDto proposePrice(AuthUser user, UUID id, int amount, Long version) {
        Booking booking = visible(user, id);
        if (!user.isCustomer() && !user.isPartner()) {
            throw new ApiException(HttpStatus.FORBIDDEN, "Only booking participants can make offers");
        }
        booking.checkVersion(version);
        booking.proposePrice(user.role(), amount, clock.instant());
        if (user.isCustomer()) {
            notifyPartner(booking, JOB_ALERT, "New price offer", booking.getReference() + " has a new price offer");
        } else {
            notifyCustomer(booking, UPDATE, "New price offer", booking.getReference() + " has a new price offer");
        }
        bookings.flush();
        return toDto(booking, user);
    }

    public BookingDto agreePrice(AuthUser user, UUID id, UUID offerId) {
        Booking booking = visible(user, id);
        if (!user.isCustomer() && !user.isPartner()) {
            throw new ApiException(HttpStatus.FORBIDDEN, "Only booking participants can accept offers");
        }
        booking.agreePrice(user.role(), offerId, clock.instant());
        if (user.isCustomer()) {
            notifyPartner(booking, JOB_ALERT, "Price agreed", booking.getReference() + " price offer was accepted");
        } else {
            notifyCustomer(booking, UPDATE, "Price agreed", booking.getReference() + " price offer was accepted");
        }
        bookings.flush();
        return toDto(booking, user);
    }

    public BookingDto accept(AuthUser user, UUID id, Long expectedVersion) {
        return accept(user, id, expectedVersion, null);
    }

    public BookingDto accept(AuthUser user, UUID id, Long expectedVersion, String sahayakPhone) {
        Booking booking = partnerBooking(user, id);
        Instant now = clock.instant();
        booking.checkPriceForAcceptance(expectedVersion);
        access.requireAccess(user.id());
        if (userAccess.consumeClientBookingFreeAccess(booking.getCustomerId())) {
            booking.markClientFreeBookingAccessUsed();
        }
        booking.moveTo(ACCEPTED, "Accepted by sahayak", now);
        booking.markAccepted(now);
        booking.attachSahayakPhone(sahayakPhone);
        notifyCustomer(booking, BOOKING, "Booking accepted",
                booking.getReference() + " was accepted by " + booking.getSahayakName());
        bookings.flush();
        return toDto(booking, user);
    }

    public BookingDto decline(AuthUser user, UUID id, String reason) {
        Booking booking = partnerBooking(user, id);
        booking.moveTo(DECLINED, "Declined by sahayak", clock.instant());
        booking.declineWith(clean(reason));
        notifyCustomer(booking, BOOKING, "Booking declined",
                booking.getReference() + " was declined by " + booking.getSahayakName());
        return toDto(booking, user);
    }

    public BookingDto cancel(AuthUser user, UUID id) {
        return cancel(user, id, null);
    }

    public BookingDto cancel(AuthUser user, UUID id, String reason) {
        Booking booking = customerBooking(user, id);
        if (booking.getStatus() == PENDING) {
            payments.refundBookingPayment(id);
            booking.moveTo(CANCELLED, "Cancelled by customer before Sahayak acceptance", clock.instant());
            notifyPartner(booking, JOB_ALERT, "Booking cancelled",
                    booking.getReference() + " was cancelled by the customer");
        } else if (booking.canRequestCustomerCancellation()) {
            booking.requestCancellation(clean(reason), clock.instant());
            notifyPartner(booking, JOB_ALERT, "Cancellation requested",
                    booking.getReference() + " cancellation request: " + clean(reason));
        } else {
            throw ApiException.conflict("Cancellation can only be requested before the service starts");
        }
        return toDto(booking, user);
    }

    public BookingDto respondToCancellation(AuthUser user, UUID id, boolean approved, String note) {
        Booking booking = partnerBooking(user, id);
        Instant now = clock.instant();
        if (approved) {
            payments.refundBookingPayment(id);
        }
        booking.respondToCancellation(approved, clean(note), now);
        if (approved) {
            booking.moveTo(CANCELLED, "Cancellation approved by Sahayak", now);
            notifyCustomer(booking, BOOKING, "Cancellation approved",
                    booking.getReference() + " was cancelled by the Sahayak");
            notifyPartner(booking, JOB_ALERT, "Booking cancelled",
                    booking.getReference() + " was cancelled after your approval");
        } else {
            notifyCustomer(booking, UPDATE, "Cancellation declined",
                    booking.getReference() + " remains active and the agreed service charge still applies");
        }
        return toDto(booking, user);
    }

    public BookingDto reschedule(AuthUser user, UUID id, Instant newTime) {
        Booking booking = customerBooking(user, id);
        Instant now = clock.instant();
        if (!booking.canReschedule()) {
            throw ApiException.conflict("Only pending or accepted bookings can be rescheduled");
        }
        if (newTime.isBefore(now.plus(RESCHEDULE_LEAD))) {
            throw ApiException.badRequest("New time must be at least 15 minutes from now");
        }
        validateAvailability(booking.getSahayakId(), newTime, booking.getId());
        long clashes = bookings.countOverlapping(booking.getSahayakId(), booking.getId(),
                newTime.minus(SLOT_SPACING), newTime.plus(SLOT_SPACING), SLOT_EXCLUDED);
        if (clashes > 0) {
            throw ApiException.conflict("The sahayak already has a booking within an hour of that time");
        }
        booking.reschedule(newTime, now);
        notifyPartner(booking, JOB_ALERT, "Booking rescheduled",
                booking.getReference() + " has been moved to a new time");
        return BookingDto.from(booking);
    }

    public BookingDto adminReschedule(UUID id, Instant newTime) {
        Booking booking = bookingOrThrow(id);
        Instant now = clock.instant();
        if (!booking.canReschedule()) {
            throw ApiException.conflict("Only pending or accepted bookings can be rescheduled");
        }
        if (newTime.isBefore(now.plus(RESCHEDULE_LEAD))) {
            throw ApiException.badRequest("New time must be at least 15 minutes from now");
        }
        validateAvailability(booking.getSahayakId(), newTime, booking.getId());
        long clashes = bookings.countOverlapping(booking.getSahayakId(), booking.getId(),
                newTime.minus(SLOT_SPACING), newTime.plus(SLOT_SPACING), SLOT_EXCLUDED);
        if (clashes > 0) {
            throw ApiException.conflict("The sahayak already has a booking within an hour of that time");
        }
        booking.reschedule(newTime, now);
        notifyCustomer(booking, UPDATE, "Booking rescheduled",
                booking.getReference() + " has been moved to a new time");
        notifyPartner(booking, JOB_ALERT, "Booking rescheduled",
                booking.getReference() + " has been moved to a new time");
        return BookingDto.from(booking);
    }

    public BookingDto adminCancel(UUID id, String note) {
        Booking booking = bookingOrThrow(id);
        payments.refundBookingPayment(id);
        booking.forceCancel(note, clock.instant());
        notifyCustomer(booking, BOOKING, "Booking cancelled",
                booking.getReference() + " was cancelled by support");
        notifyPartner(booking, JOB_ALERT, "Booking cancelled",
                booking.getReference() + " was cancelled by support");
        return BookingDto.from(booking);
    }

    private Booking bookingOrThrow(UUID id) {
        return bookings.findById(id).orElseThrow(() -> ApiException.notFound("Booking not found"));
    }

    private BookingDto toDto(Booking booking, AuthUser user) {
        Instant now = clock.instant();
        boolean maskAddress = user.isPartner() && !booking.addressVisibleToSahayak(now);
        return BookingDto.from(booking, maskAddress, now);
    }

    public BookingDto travel(AuthUser user, UUID id, int etaMinutes) {
        Booking booking = partnerBooking(user, id);
        if (!booking.addressVisibleToSahayak(clock.instant())) {
            throw ApiException.conflict("This booking opens on its unlock time");
        }
        booking.moveTo(ON_THE_WAY, "On the way", clock.instant());
        booking.recordEta(etaMinutes);
        notifyCustomer(booking, UPDATE, "Sahayak is on the way",
                "Estimated arrival in " + etaMinutes + " minutes");
        return toDto(booking, user);
    }

    public BookingDto arrive(AuthUser user, UUID id) {
        Booking booking = partnerBooking(user, id);
        Instant now = clock.instant();
        if (!booking.addressVisibleToSahayak(now)) {
            throw ApiException.conflict("This booking opens on its unlock time");
        }
        booking.moveTo(ARRIVED, "Arrived at location", now);
        issueOtp(booking, START, now);
        notifyCustomer(booking, UPDATE, "Sahayak has arrived",
                "Share your start OTP to begin the work");
        return toDto(booking, user);
    }

    @Transactional(readOnly = true)
    public OtpDto startOtp(AuthUser user, UUID id) {
        return currentOtp(customerBooking(user, id), START, ARRIVED);
    }

    @Transactional(readOnly = true)
    public OtpDto completionOtp(AuthUser user, UUID id) {
        Booking booking = customerBooking(user, id);
        requireRated(booking);
        return currentOtp(booking, COMPLETION, COMPLETION_SUBMITTED);
    }

    public BookingDto rate(AuthUser user, UUID id, int stars, String review) {
        Booking booking = customerBooking(user, id);
        booking.rate(stars, clean(review), clock.instant());
        bookings.flush();
        catalogue.publishReview(booking.getSahayakId(), booking.getId().toString(),
                booking.getCustomerName(), stars, booking.getReviewText());
        return toDto(booking, user);
    }

    private void requireRated(Booking booking) {
        if (booking.getStatus() == COMPLETION_SUBMITTED && !booking.isRated()) {
            throw ApiException.conflict("Please rate the sahayak before getting the completion OTP");
        }
    }

    public OtpDto regenerateOtp(AuthUser user, UUID id) {
        Booking booking = customerBooking(user, id);
        OtpKind kind = switch (booking.getStatus()) {
            case ARRIVED -> START;
            case COMPLETION_SUBMITTED -> COMPLETION;
            default -> throw ApiException.conflict("An OTP can only be regenerated when arrived or when completion is submitted");
        };
        if (kind == COMPLETION) {
            requireRated(booking);
        }
        issueOtp(booking, kind, clock.instant());
        return new OtpDto(booking.otpCodeFor(kind), booking.otpExpiresAt(kind));
    }

    /**
     * A wrong code is recorded as an attempt and then rejected. The transaction must still commit,
     * otherwise the attempt counter would never persist and the lockout would not work.
     */
    @Transactional(noRollbackFor = ApiException.class)
    public BookingDto verifyStartOtp(AuthUser user, UUID id, String code) {
        Booking booking = partnerBooking(user, id);
        Instant now = clock.instant();
        if (!booking.addressVisibleToSahayak(now)) {
            throw ApiException.conflict("This booking opens on its unlock time");
        }
        requireStatus(booking, ARRIVED, "The start OTP can only be verified after arriving");
        booking.verifyOtp(START, code, now, properties.otp().maxAttempts());
        booking.moveTo(START_OTP_VERIFIED, "Start OTP verified", now);
        booking.moveTo(IN_PROGRESS, "Work started", now);
        booking.markStarted(now);
        notifyCustomer(booking, UPDATE, "Work has started",
                booking.getReference() + " is in progress");
        return toDto(booking, user);
    }

    public BookingDto submitCompletion(AuthUser user, UUID id, CompletionRequest req) {
        Booking booking = partnerBooking(user, id);
        Instant now = clock.instant();
        requireStatus(booking, IN_PROGRESS, "Completion can only be submitted while work is in progress");
        String workDescription = req.workDescription() == null ? "" : req.workDescription().trim();
        List<LineItemDto> items = req.materials() == null ? List.of() : req.materials();
        List<MaterialLine> lines = items.stream()
                .map(item -> new MaterialLine(item.name().trim(), item.amount()))
                .toList();

        booking.submitCompletion(workDescription, req.serviceAmount(), lines,
                clean(req.additionalWork()), req.additionalCharges(), now);
        if (booking.completionTotal() > MAX_COMPLETION_TOTAL) {
            throw ApiException.badRequest("Total cannot exceed " + MAX_COMPLETION_TOTAL);
        }
        booking.moveTo(COMPLETION_SUBMITTED, "Completion submitted, total " + booking.completionTotal(), now);
        issueOtp(booking, COMPLETION, now);
        notifyCustomer(booking, UPDATE, "Work is complete",
                "Share your completion OTP to close the job, total " + booking.completionTotal());
        return toDto(booking, user);
    }

    @Transactional(noRollbackFor = ApiException.class)
    public BookingDto verifyCompletionOtp(AuthUser user, UUID id, String code) {
        Booking booking = partnerBooking(user, id);
        Instant now = clock.instant();
        requireStatus(booking, COMPLETION_SUBMITTED, "The completion OTP can only be verified after completion is submitted");
        booking.verifyOtp(COMPLETION, code, now, properties.otp().maxAttempts());
        booking.moveTo(COMPLETION_OTP_VERIFIED, "Completion OTP verified", now);
        booking.moveTo(COMPLETED, "Job completed", now);
        booking.markCompleted(now);
        notifyCustomer(booking, UPDATE, "Booking completed",
                booking.getReference() + " is complete. Thank you for using Sahayak");
        expiryFollowUps.schedule(booking, now);
        return toDto(booking, user);
    }

    public LocationDto shareLocation(AuthUser user, UUID id, LocationUpdateRequest req) {
        Booking booking = partnerBooking(user, id);
        requireStatus(booking, ON_THE_WAY, "Location can only be shared while you are on the way");
        Instant now = clock.instant();
        BookingLocation location = locations.findById(id)
                .map(existing -> {
                    existing.update(req.lat(), req.lng(), req.etaMinutes(), now);
                    return existing;
                })
                .orElseGet(() -> new BookingLocation(id, req.lat(), req.lng(), req.etaMinutes(), now));
        return toLocationDto(locations.save(location));
    }

    @Transactional(readOnly = true)
    public LocationDto currentLocation(AuthUser user, UUID id) {
        visible(user, id);
        return locations.findById(id)
                .map(BookingService::toLocationDto)
                .orElseThrow(() -> ApiException.notFound("No live location has been shared for this booking"));
    }

    private static LocationDto toLocationDto(BookingLocation location) {
        return new LocationDto(location.getLat(), location.getLng(), location.getEtaMinutes(),
                location.getUpdatedAt());
    }

    public PartnerLinkDto linkPartner(AuthUser user, String sahayakId) {
        requirePartner(user);
        if (!user.id().toString().equals(sahayakId)) {
            throw new ApiException(HttpStatus.FORBIDDEN, "You can only link your own listing");
        }
        catalogue.findSahayak(sahayakId).orElseThrow(() -> ApiException.notFound("Sahayak not found"));
        Optional<PartnerLink> existing = partnerLinks.findById(user.id());
        if (existing.isPresent()) {
            if (existing.get().getSahayakId().equals(sahayakId)) {
                return PartnerLinkDto.from(existing.get());
            }
            throw ApiException.conflict("This partner is already linked to a different sahayak");
        }
        if (partnerLinks.existsBySahayakId(sahayakId)) {
            throw ApiException.conflict("This sahayak is already linked to another partner");
        }
        PartnerLink link = partnerLinks.save(new PartnerLink(user.id(), sahayakId, clock.instant()));
        return PartnerLinkDto.from(link);
    }

    private void notifyCustomer(Booking booking, Kind kind, String title, String body) {
        outbox.enqueue(booking.getCustomerId(), kind, title, body, booking.getId());
    }

    private void notifyPartner(Booking booking, Kind kind, String title, String body) {
        partnerLinks.findBySahayakId(booking.getSahayakId())
                .filter(link -> link.getUserId().toString().equals(booking.getSahayakId()))
                .ifPresent(link -> outbox.enqueue(link.getUserId(), kind, title, body, booking.getId()));
    }

    private void issueOtp(Booking booking, OtpKind kind, Instant now) {
        String code = String.format("%04d", random.nextInt(10_000));
        booking.issueOtp(kind, code, now.plus(OTP_LIFETIME), now);
        // Dev delivery stub: the real SMS/push provider is not wired up yet.
        log.info("{} OTP for booking {} issued: {}", kind, booking.getReference(), code);
    }

    private OtpDto currentOtp(Booking booking, OtpKind kind, BookingStatus expected) {
        requireStatus(booking, expected, "No OTP is available while the booking is " + booking.getStatus().wireValue());
        String code = booking.otpCodeFor(kind);
        if (code == null) {
            throw ApiException.conflict("No OTP has been issued for this step");
        }
        return new OtpDto(code, booking.otpExpiresAt(kind));
    }

    private Booking visible(AuthUser user, UUID id) {
        Booking booking = bookings.findById(id).orElseThrow(() -> ApiException.notFound("Booking not found"));
        boolean allowed = user.isCustomer()
                ? booking.isOwnedBy(user.id())
                : linkedSahayakId(user).filter(booking.getSahayakId()::equals).isPresent();
        if (!allowed) {
            // Not found rather than forbidden, so ids cannot be probed.
            throw ApiException.notFound("Booking not found");
        }
        return booking;
    }

    private Booking customerBooking(AuthUser user, UUID id) {
        requireCustomer(user);
        return visible(user, id);
    }

    private Booking partnerBooking(AuthUser user, UUID id) {
        requirePartner(user);
        return visible(user, id);
    }

    private Optional<String> linkedSahayakId(AuthUser user) {
        return partnerLinks.findById(user.id()).map(PartnerLink::getSahayakId)
                .filter(id -> id.equals(user.id().toString()));
    }

    private String nextReference(Instant now) {
        long sequence = bookings.nextReferenceNumber();
        return "SHY-" + now.atZone(ZoneOffset.UTC).getYear() + "-" + String.format("%04d", sequence);
    }

    private static void requireCustomer(AuthUser user) {
        if (!user.isCustomer()) {
            throw new ApiException(HttpStatus.FORBIDDEN, "Only customers can do this");
        }
    }

    private static void requirePartner(AuthUser user) {
        if (!user.isPartner()) {
            throw new ApiException(HttpStatus.FORBIDDEN, "Only partners can do this");
        }
    }

    private static void requireStatus(Booking booking, BookingStatus expected, String message) {
        if (booking.getStatus() != expected) {
            throw ApiException.conflict(message);
        }
    }

    private void validateAvailability(String sahayakId, Instant scheduledAt, UUID excludeBookingId) {
        java.time.ZonedDateTime local = scheduledAt.atZone(IST);
        LocalDate date = local.toLocalDate();
        int minute = local.getHour() * 60 + local.getMinute();
        int weekday = local.getDayOfWeek().getValue();

        PartnerWorkingHours day = workingHours
                .findBySahayakIdOrderByWeekdayAsc(sahayakId)
                .stream()
                .filter(hours -> hours.getWeekday() == weekday)
                .findFirst()
                .orElse(null);
        if (day == null) {
            boolean shouldWork = weekday != 7;
            day = new PartnerWorkingHours(UUID.randomUUID(), sahayakId, weekday, shouldWork,
                    9 * 60, 19 * 60, 13 * 60, 14 * 60, 60, 15);
        }
        if (day == null || !day.isWorking()) {
            throw ApiException.badRequest(
                    "This Sahayak is on leave on this date. Choose another date.");
        }
        if (minute < day.getStartMinute() || minute >= day.getEndMinute()) {
            throw ApiException.badRequest(
                    "Choose a time during the Sahayak's working hours.");
        }
        if (day.getBreakStartMinute() != null && day.getBreakEndMinute() != null
                && minute >= day.getBreakStartMinute() && minute < day.getBreakEndMinute()) {
            throw ApiException.badRequest(
                    "This time falls during the Sahayak's break. Choose another slot.");
        }

        for (PartnerBlock block : blocks.findBySahayakIdAndBlockDateBetween(
                sahayakId, date, date)) {
            if (block.isFullDay()
                    || (block.getStartMinute() != null
                    && block.getEndMinute() != null
                    && minute >= block.getStartMinute()
                    && minute < block.getEndMinute())) {
                throw ApiException.badRequest(
                        "This Sahayak is on leave on this date. Choose another date.");
            }
        }

        UUID excludedId = excludeBookingId == null ? UUID.fromString("00000000-0000-0000-0000-000000000000")
                : excludeBookingId;
        long clashes = bookings.countOverlapping(sahayakId, excludedId,
                scheduledAt.minus(SLOT_SPACING), scheduledAt.plus(SLOT_SPACING), SLOT_EXCLUDED);
        if (clashes > 0) {
            throw ApiException.conflict(
                    "The Sahayak already has a booking within an hour of that time");
        }
    }

    private static String clean(String value) {
        return value == null || value.isBlank() ? null : value.trim();
    }
}
