package com.sahayak.booking.repository;

import com.sahayak.booking.domain.SupportTicketEvent;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.UUID;

public interface SupportTicketEventRepository extends JpaRepository<SupportTicketEvent, Long> {

    List<SupportTicketEvent> findByTicketIdOrderByIdAsc(UUID ticketId);
}
