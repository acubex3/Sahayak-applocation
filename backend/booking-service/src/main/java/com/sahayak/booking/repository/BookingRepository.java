package com.sahayak.booking.repository;

import com.sahayak.booking.domain.Booking;
import com.sahayak.booking.domain.BookingPaymentStatus;
import com.sahayak.booking.domain.BookingStatus;
import jakarta.persistence.LockModeType;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.time.Instant;
import java.util.Collection;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

public interface BookingRepository extends JpaRepository<Booking, UUID> {

    interface CustomerAggregate {
        UUID getCustomerId();
        long getTotalBookings();
        long getCompletedBookings();
        Long getPaidAmount();
        Double getFeedbackScore();
    }

    Page<Booking> findByCustomerIdOrderByCreatedAtDesc(UUID customerId, Pageable pageable);

    List<Booking> findTop500ByOrderByCreatedAtDesc();

    @Query("""
            select b.customerId as customerId,
                   count(b) as totalBookings,
                   sum(case when b.status = :completed then 1 else 0 end) as completedBookings,
                   sum(case when b.paymentStatus = :paid then coalesce(b.offerAmount, b.baseAmount) else 0 end) as paidAmount,
                   avg(b.rating) as feedbackScore
            from Booking b
            group by b.customerId
            """)
    List<CustomerAggregate> summarizeCustomers(@Param("completed") BookingStatus completed,
                                               @Param("paid") BookingPaymentStatus paid);

    Page<Booking> findBySahayakIdOrderByScheduledAtDesc(String sahayakId, Pageable pageable);

    List<Booking> findBySahayakIdAndStatus(String sahayakId, BookingStatus status);

    List<Booking> findBySahayakIdAndScheduledAtGreaterThanEqualAndScheduledAtLessThanAndStatusNotIn(
            String sahayakId, Instant start, Instant end, Collection<BookingStatus> excludedStatuses);

    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("""
            select b from Booking b
            where b.status = :status
              and b.customerReminderSentAt is null
              and b.scheduledAt > :now
              and b.scheduledAt <= :windowEnd
            order by b.scheduledAt
            """)
    List<Booking> findDueCustomerReminders(@Param("status") BookingStatus status,
                                           @Param("now") Instant now,
                                           @Param("windowEnd") Instant windowEnd,
                                           Pageable pageable);

    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("select b from Booking b where b.id = :id")
    Optional<Booking> findForUpdate(@Param("id") UUID id);

    boolean existsByCustomerIdAndSahayakIdAndStatusAndScheduledAt(UUID customerId, String sahayakId,
                                                                  BookingStatus status, Instant scheduledAt);

    @Query("""
            select count(b) from Booking b
            where b.sahayakId = :sahayakId
              and b.id <> :excludeId
              and b.scheduledAt > :from
              and b.scheduledAt < :to
              and b.status not in :excluded
            """)
    long countOverlapping(@Param("sahayakId") String sahayakId,
                          @Param("excludeId") UUID excludeId,
                          @Param("from") Instant from,
                          @Param("to") Instant to,
                          @Param("excluded") Collection<BookingStatus> excluded);

    @Query("""
            select b.status, count(b) from Booking b group by b.status
            """)
    List<Object[]> countGroupedByStatus();

    @Query(value = "SELECT nextval('booking_reference_seq')", nativeQuery = true)
    Long nextReferenceNumber();
}
