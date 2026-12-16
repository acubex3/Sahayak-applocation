package com.sahayak.catalogue.repository;

import com.sahayak.catalogue.domain.PartnerRateProposal;
import org.springframework.data.jpa.repository.JpaRepository;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

public interface PartnerRateProposalRepository extends JpaRepository<PartnerRateProposal, UUID> {
    List<PartnerRateProposal> findBySahayakIdAndStatusOrderByCreatedAtDesc(String id, String status);
    Optional<PartnerRateProposal> findByIdAndSahayakId(UUID id, String sahayakId);
    Optional<PartnerRateProposal> findFirstBySahayakIdAndTitleIgnoreCaseOrderByCreatedAtDesc(
            String id, String title);
}
