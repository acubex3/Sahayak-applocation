package com.sahayak.booking.repository;

import com.sahayak.booking.domain.PartnerLink;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.Optional;
import java.util.UUID;

public interface PartnerLinkRepository extends JpaRepository<PartnerLink, UUID> {

    boolean existsBySahayakId(String sahayakId);

    Optional<PartnerLink> findBySahayakId(String sahayakId);

    Optional<PartnerLink> findByUserId(UUID userId);
}
