package com.sahayak.booking.service;

import jakarta.persistence.EntityManager;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Duration;
import java.time.Instant;
import java.util.List;
import java.util.UUID;

/**
 * DPDP erasure and retention for booking data. Personal fields are overwritten, while amounts, dates and
 * statuses are kept because tax rules need them. Bookings older than eight years are removed entirely.
 */
@Slf4j
@Service
@RequiredArgsConstructor
public class PrivacyDataService {

    static final Duration RETENTION = Duration.ofDays(8 * 365L);
    private static final String ERASED_PERSON = "Erased user";

    private final EntityManager em;

    @Transactional
    public void eraseUser(UUID userId) {
        String requesterId = userId.toString();

        em.createNativeQuery("""
                UPDATE support_ticket_messages m SET sender_name = :erased, body = 'Erased'
                FROM support_tickets t
                WHERE m.ticket_id = t.id AND t.requester_id = :requesterId
                  AND m.sender_type = t.requester_type AND m.sender_name = t.requester_name
                """)
                .setParameter("erased", ERASED_PERSON)
                .setParameter("requesterId", requesterId)
                .executeUpdate();
        em.createNativeQuery("""
                UPDATE support_ticket_events e SET actor = :erased
                FROM support_tickets t
                WHERE e.ticket_id = t.id AND t.requester_id = :requesterId AND e.actor = t.requester_name
                """)
                .setParameter("erased", ERASED_PERSON)
                .setParameter("requesterId", requesterId)
                .executeUpdate();
        em.createNativeQuery("""
                UPDATE support_tickets SET requester_name = :erased, description = 'Erased',
                       requester_id = NULL, user_id = NULL
                WHERE requester_id = :requesterId OR user_id = :userId
                """)
                .setParameter("erased", ERASED_PERSON)
                .setParameter("requesterId", requesterId)
                .setParameter("userId", userId)
                .executeUpdate();

        em.createNativeQuery("""
                DELETE FROM booking_locations
                WHERE booking_id IN (SELECT id FROM bookings WHERE customer_id = :userId)
                """)
                .setParameter("userId", userId)
                .executeUpdate();
        em.createNativeQuery("""
                UPDATE bookings SET customer_name = 'Erased customer', address = 'Erased',
                       requirements = 'Erased', start_otp_code = NULL, completion_otp_code = NULL,
                       customer_phone = NULL, review_text = NULL
                WHERE customer_id = :userId
                """)
                .setParameter("userId", userId)
                .executeUpdate();

        List<?> sahayakIds = em.createNativeQuery("SELECT sahayak_id FROM partner_links WHERE user_id = :userId")
                .setParameter("userId", userId)
                .getResultList();
        for (Object sahayakId : sahayakIds) {
            em.createNativeQuery("""
                    UPDATE bookings SET sahayak_name = 'Erased partner', sahayak_title = 'Erased',
                           sahayak_phone = NULL
                    WHERE sahayak_id = :sahayakId
                    """)
                    .setParameter("sahayakId", sahayakId)
                    .executeUpdate();
            em.createNativeQuery("DELETE FROM partner_working_hours WHERE sahayak_id = :sahayakId")
                    .setParameter("sahayakId", sahayakId)
                    .executeUpdate();
            em.createNativeQuery("DELETE FROM partner_blocks WHERE sahayak_id = :sahayakId")
                    .setParameter("sahayakId", sahayakId)
                    .executeUpdate();
        }
        em.createNativeQuery("DELETE FROM partner_links WHERE user_id = :userId")
                .setParameter("userId", userId)
                .executeUpdate();
        em.createNativeQuery("DELETE FROM notification_outbox WHERE user_id = :userId")
                .setParameter("userId", userId)
                .executeUpdate();
        log.info("Erased booking personal data for user {}", userId);
    }

    @Scheduled(cron = "${sahayak.retention.cron:0 15 3 * * *}")
    @Transactional
    public void purgeExpiredBookings() {
        Instant cutoff = Instant.now().minus(RETENTION);
        String expired = "SELECT id FROM bookings WHERE created_at < :cutoff AND status IN ('COMPLETED', 'CANCELLED')";
        em.createNativeQuery("DELETE FROM booking_interventions WHERE booking_id IN (" + expired + ")")
                .setParameter("cutoff", cutoff)
                .executeUpdate();
        em.createNativeQuery("DELETE FROM booking_locations WHERE booking_id IN (" + expired + ")")
                .setParameter("cutoff", cutoff)
                .executeUpdate();
        int removed = em.createNativeQuery("DELETE FROM bookings WHERE id IN (" + expired + ")")
                .setParameter("cutoff", cutoff)
                .executeUpdate();
        if (removed > 0) {
            log.info("Purged {} bookings past the 8-year retention period", removed);
        }
    }
}
