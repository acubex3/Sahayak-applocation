package com.sahayak.catalogue.service;

import com.sahayak.catalogue.domain.PartnerRateProposal;
import com.sahayak.catalogue.domain.Sahayak;
import com.sahayak.catalogue.domain.SahayakRate;
import com.sahayak.catalogue.repository.PartnerRateProposalRepository;
import com.sahayak.catalogue.repository.SahayakRateRepository;
import com.sahayak.catalogue.repository.SahayakRepository;
import com.sahayak.catalogue.web.dto.CatalogueDtos.RateDto;
import com.sahayak.common.error.ApiException;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Instant;
import java.util.List;
import java.util.UUID;

@Service
public class PartnerRateService {
    public record ProposalRequest(@NotBlank @Size(max = 160) String title,
                                  @Size(max = 255) String subtitle,
                                  @NotNull @Min(0) @Max(50000) Integer price) {}
    public record ProposalDto(UUID id, String title, String subtitle, int price, Instant createdAt) {
        static ProposalDto from(PartnerRateProposal p) {
            return new ProposalDto(p.getId(), p.getTitle(), p.getSubtitle(), p.getPrice(), p.getCreatedAt());
        }
    }
    public record RatesDto(List<RateDto> approved, List<ProposalDto> pending) {}

    private final SahayakRepository sahayaks;
    private final SahayakRateRepository rates;
    private final PartnerRateProposalRepository proposals;

    public PartnerRateService(SahayakRepository sahayaks, SahayakRateRepository rates,
                              PartnerRateProposalRepository proposals) {
        this.sahayaks = sahayaks;
        this.rates = rates;
        this.proposals = proposals;
    }

    @Transactional(readOnly = true)
    public RatesDto list(String id) {
        Sahayak partner = sahayaks.findById(id).orElseThrow(() -> ApiException.notFound("Listing not found"));
        return new RatesDto(partner.getRates().stream().filter(SahayakRate::isPartnerApproved)
                .map(RateDto::from).toList(),
                proposals.findBySahayakIdAndStatusOrderByCreatedAtDesc(id, "PENDING")
                        .stream().map(ProposalDto::from).toList());
    }

    @Transactional
    public ProposalDto propose(String id, ProposalRequest request) {
        lock(id);
        String title = request.title().trim();
        for (PartnerRateProposal p : proposals.findBySahayakIdAndStatusOrderByCreatedAtDesc(id, "PENDING")) {
            if (p.getTitle().equalsIgnoreCase(title)) p.supersede();
        }
        PartnerRateProposal proposal = new PartnerRateProposal(id, title,
                request.subtitle() == null ? "" : request.subtitle().trim(), request.price());
        return ProposalDto.from(proposals.save(proposal));
    }

    @Transactional
    public RatesDto accept(String id, UUID proposalId) {
        Sahayak partner = lock(id);
        PartnerRateProposal proposal = proposals.findByIdAndSahayakId(proposalId, id)
                .orElseThrow(() -> ApiException.notFound("Rate proposal not found"));
        if (!"PENDING".equals(proposal.getStatus())) {
            throw ApiException.conflict("Rate proposal is no longer pending. Refresh and try again");
        }
        SahayakRate rate = partner.getRates().stream()
                .filter(r -> r.getTitle().equalsIgnoreCase(proposal.getTitle())).findFirst().orElse(null);
        if (rate == null) {
            int order = partner.getRates().stream().mapToInt(SahayakRate::getSortOrder).max().orElse(-1) + 1;
            rate = new SahayakRate(partner, order, proposal.getTitle(), proposal.getSubtitle(), proposal.getPrice());
            partner.getRates().add(rate);
        } else {
            rate.approve(proposal.getTitle(), proposal.getSubtitle(), proposal.getPrice());
        }
        rates.save(rate);
        proposal.accept();
        proposals.flush();
        return new RatesDto(partner.getRates().stream().filter(SahayakRate::isPartnerApproved)
                .map(RateDto::from).toList(),
                proposals.findBySahayakIdAndStatusOrderByCreatedAtDesc(id, "PENDING")
                        .stream().map(ProposalDto::from).toList());
    }

    private Sahayak lock(String id) {
        return sahayaks.findForRateUpdate(id).orElseThrow(() -> ApiException.notFound("Listing not found"));
    }
}
