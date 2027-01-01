package com.sahayak.booking.domain;

import com.sahayak.common.error.ApiException;
import jakarta.persistence.CascadeType;
import jakarta.persistence.CollectionTable;
import jakarta.persistence.Column;
import jakarta.persistence.ElementCollection;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import jakarta.persistence.FetchType;
import jakarta.persistence.Id;
import jakarta.persistence.JoinColumn;
import jakarta.persistence.OneToMany;
import jakarta.persistence.OrderBy;
import jakarta.persistence.OrderColumn;
import jakarta.persistence.Table;
import jakarta.persistence.Version;
import lombok.AccessLevel;
import lombok.Getter;
import lombok.NoArgsConstructor;
import org.hibernate.annotations.JdbcTypeCode;
import org.hibernate.type.SqlTypes;

import java.time.Instant;
import java.util.ArrayList;
import java.util.List;
import java.util.UUID;

@Entity
@Table(name = "bookings")
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class Booking {

    public enum OtpKind { START, COMPLETION }
    public enum CancellationRequestStatus { NONE, REQUESTED, APPROVED, REJECTED }

    @Id
    private UUID id;

    @Version
    @Column(name = "version", nullable = false)
    private long version;

    @Column(name = "reference", nullable = false, unique = true, length = 32)
    private String reference;

    @Column(name = "customer_id", nullable = false)
    private UUID customerId;

    @Column(name = "customer_name", nullable = false, length = 120)
    private String customerName;

    @Column(name = "sahayak_id", nullable = false, length = 64)
    private String sahayakId;

    @Column(name = "sahayak_name", nullable = false, length = 120)
    private String sahayakName;

    @Column(name = "sahayak_title", nullable = false, length = 160)
    private String sahayakTitle;

    @Column(name = "category_name", nullable = false, length = 80)
    private String categoryName;

    @Column(name = "service", nullable = false, length = 160)
    private String service;

    @Column(name = "requirements", nullable = false, columnDefinition = "TEXT")
    private String requirements;

    @Column(name = "address", nullable = false, length = 255)
    private String address;

    @Column(name = "scheduled_at", nullable = false)
    private Instant scheduledAt;

    @Column(name = "base_amount", nullable = false)
    private int baseAmount;

    @Column(name = "price_agreement_enabled", nullable = false)
    private boolean priceAgreementEnabled;

    @Column(name = "offer_id")
    private UUID offerId;

    @Column(name = "offer_amount")
    private Integer offerAmount;

    @Column(name = "offer_by")
    private String offerBy;

    @Enumerated(EnumType.STRING)
    @Column(name = "status", nullable = false, length = 32)
    private BookingStatus status;

    @Enumerated(EnumType.STRING)
    @Column(name = "payment_status", nullable = false, length = 32)
    private BookingPaymentStatus paymentStatus = BookingPaymentStatus.PAY_AFTER_SERVICE;

    @Column(name = "client_free_booking_access_used", nullable = false)
    private boolean clientFreeBookingAccessUsed;

    @Enumerated(EnumType.STRING)
    @Column(name = "cancellation_request_status", nullable = false, length = 16)
    private CancellationRequestStatus cancellationRequestStatus = CancellationRequestStatus.NONE;

    @Column(name = "cancellation_reason", length = 500)
    private String cancellationReason;

    @Column(name = "cancellation_requested_at")
    private Instant cancellationRequestedAt;

    @Column(name = "cancellation_response_note", length = 500)
    private String cancellationResponseNote;

    @Column(name = "cancellation_responded_at")
    private Instant cancellationRespondedAt;

    @Column(name = "urgent", nullable = false)
    private boolean urgent;

    @Column(name = "eta_minutes")
    private Integer etaMinutes;

    @Column(name = "accepted_at")
    private Instant acceptedAt;

    @Column(name = "started_at")
    private Instant startedAt;

    @Column(name = "completed_at")
    private Instant completedAt;

    @Column(name = "decline_reason", length = 255)
    private String declineReason;

    @Column(name = "start_otp_code", length = 4)
    private String startOtpCode;

    @Column(name = "start_otp_expires_at")
    private Instant startOtpExpiresAt;

    @Column(name = "start_otp_attempts", nullable = false)
    private int startOtpAttempts;

    @Column(name = "completion_otp_code", length = 4)
    private String completionOtpCode;

    @Column(name = "completion_otp_expires_at")
    private Instant completionOtpExpiresAt;

    @Column(name = "completion_otp_attempts", nullable = false)
    private int completionOtpAttempts;

    @Column(name = "completion_work_description", columnDefinition = "TEXT")
    private String completionWorkDescription;

    @Column(name = "completion_service_amount")
    private Integer completionServiceAmount;

    @Column(name = "completion_additional_work", columnDefinition = "TEXT")
    private String completionAdditionalWork;

    @Column(name = "completion_additional_charges")
    private Integer completionAdditionalCharges;

    @Column(name = "completion_submitted_at")
    private Instant completionSubmittedAt;

    @ElementCollection(fetch = FetchType.LAZY)
    @CollectionTable(name = "booking_materials", joinColumns = @JoinColumn(name = "booking_id"))
    @OrderColumn(name = "sort_order")
    private List<MaterialLine> materials = new ArrayList<>();

    @OneToMany(mappedBy = "booking", cascade = CascadeType.ALL, orphanRemoval = true)
    @OrderBy("id ASC")
    private List<BookingEvent> events = new ArrayList<>();

    @Column(name = "created_at", nullable = false, updatable = false)
    private Instant createdAt;

    @Column(name = "customer_phone", length = 15)
    private String customerPhone;

    @Column(name = "sahayak_phone", length = 15)
    private String sahayakPhone;

    @JdbcTypeCode(SqlTypes.SMALLINT)
    @Column(name = "rating")
    private Integer rating;

    @Column(name = "review_text", length = 500)
    private String reviewText;

    @Column(name = "rated_at")
    private Instant ratedAt;

    @Column(name = "updated_at", nullable = false)
    private Instant updatedAt;

    public static Booking request(String reference, UUID customerId, String customerName,
                                  String sahayakId, String sahayakName, String sahayakTitle,
                                  String categoryName, String service, String requirements,
                                  String address, Instant scheduledAt, int baseAmount,
                                  boolean urgent, Instant now) {
        Booking b = new Booking();
        b.id = UUID.randomUUID();
        b.reference = reference;
        b.customerId = customerId;
        b.customerName = customerName;
        b.sahayakId = sahayakId;
        b.sahayakName = sahayakName;
        b.sahayakTitle = sahayakTitle;
        b.categoryName = categoryName;
        b.service = service;
        b.requirements = requirements;
        b.address = address;
        b.scheduledAt = scheduledAt;
        b.baseAmount = baseAmount;
        b.urgent = urgent;
        b.status = BookingStatus.PENDING;
        b.createdAt = now;
        b.updatedAt = now;
        b.events.add(new BookingEvent(b, BookingStatus.PENDING, "Booking requested", now));
        return b;
    }

    public boolean isOwnedBy(UUID customerId) {
        return this.customerId.equals(customerId);
    }

    public void attachCustomerPhone(String phone) {
        customerPhone = phone;
    }

    public void attachSahayakPhone(String phone) {
        if (phone != null) {
            sahayakPhone = phone;
        }
    }

    /** Phone numbers are shared while the job is under way; far-ahead bookings reveal them 2 hours before the slot. */
    public boolean contactVisible() {
        return contactVisible(Instant.now());
    }

    public boolean contactVisible(Instant now) {
        boolean live = switch (status) {
            case ACCEPTED, ON_THE_WAY, ARRIVED, START_OTP_VERIFIED, IN_PROGRESS, COMPLETION_SUBMITTED -> true;
            default -> false;
        };
        if (!live) return false;
        return nowAtOrAfterUnlock(now);
    }

    public boolean addressVisibleToSahayak() {
        return addressVisibleToSahayak(Instant.now());
    }

    public boolean addressVisibleToSahayak(Instant now) {
        return switch (status) {
            case ACCEPTED, ON_THE_WAY, ARRIVED, START_OTP_VERIFIED, IN_PROGRESS,
                    COMPLETION_SUBMITTED, COMPLETION_OTP_VERIFIED, COMPLETED -> true;
            default -> false;
        } && nowAtOrAfterUnlock(now);
    }

    private boolean nowAtOrAfterUnlock(Instant now) {
        java.time.ZoneId ist = java.time.ZoneId.of("Asia/Kolkata");
        java.time.ZonedDateTime slot = scheduledAt.atZone(ist);
        Instant unlock;
        if (slot.getHour() < 8) {
            unlock = scheduledAt.minus(java.time.Duration.ofHours(2));
        } else {
            unlock = slot.toLocalDate().atStartOfDay(ist).plusHours(6).toInstant();
        }
        if (status == BookingStatus.ACCEPTED && acceptedAt != null
                && scheduledAt.atZone(ist).toLocalDate().equals(acceptedAt.atZone(ist).toLocalDate())
                && acceptedAt.isAfter(unlock)) {
            unlock = acceptedAt;
        }
        return !now.isBefore(unlock);
    }

    public boolean isRated() {
        return rating != null;
    }

    public void rate(int stars, String review, Instant now) {
        if (status != BookingStatus.COMPLETION_SUBMITTED) {
            throw ApiException.conflict("You can rate once the sahayak has submitted the work");
        }
        rating = stars;
        reviewText = review;
        ratedAt = now;
        updatedAt = now;
    }

    public void enablePriceAgreement() {
        priceAgreementEnabled = true;
    }

    public void setPaymentStatus(BookingPaymentStatus paymentStatus) {
        this.paymentStatus = paymentStatus;
    }

    public void markClientFreeBookingAccessUsed() {
        clientFreeBookingAccessUsed = true;
    }

    public void proposePrice(String actor, int amount, Instant now) {
        requirePriceNegotiation();
        if (!"CUSTOMER".equals(actor) && !"SAHAYAK".equals(actor)) {
            throw ApiException.badRequest("Invalid offer author");
        }
        if (amount < 0 || amount > 50_000) {
            throw ApiException.badRequest("Offer must be between 0 and 50000");
        }
        offerId = UUID.randomUUID();
        offerAmount = amount;
        offerBy = actor;
        updatedAt = now;
    }

    public void agreePrice(String actor, UUID expectedOfferId, Instant now) {
        requirePriceNegotiation();
        if (offerId == null || !offerId.equals(expectedOfferId)) {
            throw ApiException.conflict("The offer has changed. Refresh and try again");
        }
        if (!"CUSTOMER".equals(actor) && !"SAHAYAK".equals(actor)) {
            throw ApiException.badRequest("Invalid offer recipient");
        }
        if (offerBy.equals(actor)) {
            throw ApiException.conflict("The other party must accept this offer");
        }
        baseAmount = offerAmount;
        offerId = null;
        offerAmount = null;
        offerBy = null;
        updatedAt = now;
    }

    public void checkPriceForAcceptance(Long expectedVersion) {
        if (!priceAgreementEnabled) return;
        if (expectedVersion == null) {
            throw ApiException.conflict("Please update the app to review and accept the agreed service price");
        }
        if (offerId != null) {
            throw ApiException.conflict("Agree on the outstanding price offer before accepting");
        }
        checkVersion(expectedVersion);
    }

    public void checkVersion(Long expectedVersion) {
        if (expectedVersion == null || expectedVersion != version) {
            throw ApiException.conflict("Booking changed. Refresh and confirm the current price");
        }
    }

    private void requirePriceNegotiation() {
        if (!priceAgreementEnabled || status != BookingStatus.PENDING) {
            throw ApiException.conflict("Price negotiation is unavailable for this booking");
        }
    }

    public boolean canReschedule() {
        return status == BookingStatus.PENDING || status == BookingStatus.ACCEPTED;
    }

    public boolean canRequestCustomerCancellation() {
        return status == BookingStatus.ACCEPTED
                || status == BookingStatus.ON_THE_WAY
                || status == BookingStatus.ARRIVED;
    }

    public void requestCancellation(String reason, Instant now) {
        if (!canRequestCustomerCancellation()) {
            throw ApiException.conflict("Cancellation can only be requested before the service starts");
        }
        if (cancellationRequestStatus == CancellationRequestStatus.REQUESTED) {
            throw ApiException.conflict("A cancellation request is already awaiting the Sahayak");
        }
        cancellationRequestStatus = CancellationRequestStatus.REQUESTED;
        cancellationReason = reason;
        cancellationRequestedAt = now;
        cancellationResponseNote = null;
        cancellationRespondedAt = null;
        updatedAt = now;
        events.add(new BookingEvent(this, status, "Customer requested cancellation", now));
    }

    public void respondToCancellation(boolean approved, String note, Instant now) {
        if (cancellationRequestStatus != CancellationRequestStatus.REQUESTED) {
            throw ApiException.conflict("There is no cancellation request awaiting a response");
        }
        cancellationRequestStatus = approved
                ? CancellationRequestStatus.APPROVED
                : CancellationRequestStatus.REJECTED;
        cancellationResponseNote = note;
        cancellationRespondedAt = now;
        updatedAt = now;
        events.add(new BookingEvent(this, status,
                approved ? "Sahayak approved cancellation" : "Sahayak rejected cancellation", now));
    }

    public boolean isOpenForSlot() {
        return status != BookingStatus.DECLINED && status != BookingStatus.CANCELLED;
    }

    public void moveTo(BookingStatus next, String note, Instant now) {
        if (cancellationRequestStatus == CancellationRequestStatus.REQUESTED
                && next != BookingStatus.CANCELLED) {
            throw ApiException.conflict("Resolve the pending cancellation request before progressing the booking");
        }
        if (!status.canMoveTo(next)) {
            throw ApiException.conflict("Cannot move booking from " + status.wireValue()
                    + " to " + next.wireValue());
        }
        status = next;
        updatedAt = now;
        events.add(new BookingEvent(this, next, note, now));
    }

    public void reschedule(Instant newScheduledAt, Instant now) {
        scheduledAt = newScheduledAt;
        updatedAt = now;
        events.add(new BookingEvent(this, status, "Rescheduled to " + newScheduledAt, now));
    }

    /** Operations override: cancels a live booking from any non-terminal state. */
    public void forceCancel(String note, Instant now) {
        if (status == BookingStatus.COMPLETED || status == BookingStatus.CANCELLED
                || status == BookingStatus.DECLINED) {
            throw ApiException.conflict("Booking is already " + status.wireValue());
        }
        status = BookingStatus.CANCELLED;
        updatedAt = now;
        events.add(new BookingEvent(this, BookingStatus.CANCELLED, note, now));
    }


    public void markAccepted(Instant now) {
        acceptedAt = now;
    }

    public void markStarted(Instant now) {
        startedAt = now;
    }

    public void markCompleted(Instant now) {
        completedAt = now;
    }

    public void declineWith(String reason) {
        declineReason = reason;
    }

    public void recordEta(int minutes) {
        etaMinutes = minutes;
    }

    public void issueOtp(OtpKind kind, String code, Instant expiresAt, Instant now) {
        if (kind == OtpKind.START) {
            startOtpCode = code;
            startOtpExpiresAt = expiresAt;
            startOtpAttempts = 0;
        } else {
            completionOtpCode = code;
            completionOtpExpiresAt = expiresAt;
            completionOtpAttempts = 0;
        }
        updatedAt = now;
    }

    public String otpCodeFor(OtpKind kind) {
        return kind == OtpKind.START ? startOtpCode : completionOtpCode;
    }

    public Instant otpExpiresAt(OtpKind kind) {
        return kind == OtpKind.START ? startOtpExpiresAt : completionOtpExpiresAt;
    }

    /**
     * Checks the code and records a failed attempt. A wrong guess increments the counter
     * and throws, so callers must not roll back the transaction on this exception.
     */
    public void verifyOtp(OtpKind kind, String given, Instant now, int maxAttempts) {
        String code = otpCodeFor(kind);
        Instant expiresAt = otpExpiresAt(kind);
        if (code == null || expiresAt == null) {
            throw ApiException.conflict("No OTP has been issued for this step");
        }
        if (!now.isBefore(expiresAt)) {
            throw ApiException.conflict("OTP has expired; ask the customer to regenerate it");
        }
        int attempts = kind == OtpKind.START ? startOtpAttempts : completionOtpAttempts;
        if (attempts >= maxAttempts) {
            throw ApiException.conflict("Too many wrong attempts; ask the customer to regenerate the OTP");
        }
        if (!code.equals(given)) {
            if (kind == OtpKind.START) {
                startOtpAttempts++;
            } else {
                completionOtpAttempts++;
            }
            updatedAt = now;
            throw ApiException.badRequest("Incorrect OTP");
        }
        if (kind == OtpKind.START) {
            startOtpCode = null;
            startOtpExpiresAt = null;
        } else {
            completionOtpCode = null;
            completionOtpExpiresAt = null;
        }
        updatedAt = now;
    }

    public void submitCompletion(String workDescription, int serviceAmount, List<MaterialLine> lineItems,
                                 String additionalWork, int additionalCharges, Instant now) {
        if (priceAgreementEnabled && (serviceAmount != baseAmount || additionalCharges != 0)) {
            throw ApiException.badRequest("The agreed service price cannot be changed; add named materials only");
        }
        completionWorkDescription = workDescription;
        completionServiceAmount = serviceAmount;
        completionAdditionalWork = additionalWork;
        completionAdditionalCharges = additionalCharges;
        completionSubmittedAt = now;
        materials.clear();
        materials.addAll(lineItems);
    }

    public long completionTotal() {
        long total = completionServiceAmount == null ? 0 : completionServiceAmount;
        total += completionAdditionalCharges == null ? 0 : completionAdditionalCharges;
        for (MaterialLine line : materials) {
            total += line.getAmount();
        }
        return total;
    }
}
