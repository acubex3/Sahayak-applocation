package com.sahayak.booking.repository;

import com.sahayak.booking.domain.BookingLocation;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.UUID;

public interface BookingLocationRepository extends JpaRepository<BookingLocation, UUID> {
}
