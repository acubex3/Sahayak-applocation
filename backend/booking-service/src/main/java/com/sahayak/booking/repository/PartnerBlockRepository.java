package com.sahayak.booking.repository;

import com.sahayak.booking.domain.PartnerBlock;
import org.springframework.data.jpa.repository.JpaRepository;

import java.time.LocalDate;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

public interface PartnerBlockRepository extends JpaRepository<PartnerBlock, UUID> {

    List<PartnerBlock> findBySahayakIdOrderByBlockDateAscStartMinuteAsc(String sahayakId);

    List<PartnerBlock> findBySahayakIdAndBlockDateBetween(String sahayakId, LocalDate from, LocalDate to);

    Optional<PartnerBlock> findByIdAndSahayakId(UUID id, String sahayakId);
}
