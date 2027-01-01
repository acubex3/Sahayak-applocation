package com.sahayak.booking.repository;

import com.sahayak.booking.domain.GooglePlayPurchase;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.Optional;
import java.util.UUID;

public interface GooglePlayPurchaseRepository extends JpaRepository<GooglePlayPurchase, UUID> {
    Optional<GooglePlayPurchase> findByPurchaseTokenHash(String purchaseTokenHash);
}
