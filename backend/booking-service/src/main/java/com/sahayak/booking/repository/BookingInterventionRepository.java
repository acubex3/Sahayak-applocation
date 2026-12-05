package com.sahayak.booking.repository;

import com.sahayak.booking.domain.BookingIntervention;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.UUID;

public interface BookingInterventionRepository extends JpaRepository<BookingIntervention, Long> {

    List<BookingIntervention> findByBookingIdOrderByIdAsc(UUID bookingId);
}
