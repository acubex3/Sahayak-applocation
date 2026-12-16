package com.sahayak.booking.repository;

import com.sahayak.booking.domain.SupportTicket;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;

import java.util.List;
import java.util.UUID;

public interface SupportTicketRepository extends JpaRepository<SupportTicket, UUID> {

    interface RequesterTicketCount {
        String getRequesterId();
        long getTicketCount();
    }

    List<SupportTicket> findByUserIdOrderByCreatedAtDesc(UUID userId);

    List<SupportTicket> findTop500ByOrderByCreatedAtDesc();

    @Query("""
            select t.requesterId as requesterId, count(t) as ticketCount
            from SupportTicket t
            where t.requesterId is not null
            group by t.requesterId
            """)
    List<RequesterTicketCount> countGroupedByRequester();

    @Query(value = "SELECT nextval('support_reference_seq')", nativeQuery = true)
    Long nextReferenceNumber();
}
