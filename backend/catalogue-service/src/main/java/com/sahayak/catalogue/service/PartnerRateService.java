package com.sahayak.catalogue.service;

import com.sahayak.catalogue.domain.Category;
import com.sahayak.catalogue.domain.PartnerRateProposal;
import com.sahayak.catalogue.domain.Sahayak;
import com.sahayak.catalogue.domain.SahayakRate;
import com.sahayak.catalogue.repository.CategoryRepository;
import com.sahayak.catalogue.repository.PartnerRateProposalRepository;
import com.sahayak.catalogue.repository.SahayakRateRepository;
import com.sahayak.catalogue.repository.SahayakRepository;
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
    public record PartnerRateDto(Long id, String title, String subtitle, int price) {
        static PartnerRateDto from(SahayakRate rate) {
            return new PartnerRateDto(rate.getId(), rate.getTitle(), rate.getSubtitle(), rate.getPrice());
        }
    }
    public record RatesDto(List<PartnerRateDto> approved, List<ProposalDto> pending) {}

    private final SahayakRepository sahayaks;
    private final SahayakRateRepository rates;
    private final PartnerRateProposalRepository proposals;
    private final CategoryRepository categories;

    public PartnerRateService(SahayakRepository sahayaks, SahayakRateRepository rates,
                              PartnerRateProposalRepository proposals, CategoryRepository categories) {
        this.sahayaks = sahayaks;
        this.rates = rates;
        this.proposals = proposals;
        this.categories = categories;
    }

    static String defaultTitle(Category category) {
        return category.getName() + " service";
    }

    /**
     * Offers the category's standard charge to a partner who has no approved price yet.
     * The partner can accept it or propose a different one.
     */
    private void offerDefaultCharge(Sahayak partner) {
        boolean hasApproved = partner.getRates().stream().anyMatch(SahayakRate::isPartnerApproved);
        if (hasApproved || partner.getCategoryId() == null) return;
        Category category = categories.findById(partner.getCategoryId()).orElse(null);
        if (category == null || category.getServiceCharge() <= 0) return;
        List<PartnerRateProposal> pending =
                proposals.findBySahayakIdAndStatusOrderByCreatedAtDesc(partner.getId(), "PENDING");
        String title = defaultTitle(category);
        PartnerRateProposal latest = proposals
                .findFirstBySahayakIdAndTitleIgnoreCaseOrderByCreatedAtDesc(partner.getId(), title)
                .orElse(null);
        if (latest != null && "WITHDRAWN".equals(latest.getStatus())
                && latest.getPrice() == category.getServiceCharge()) {
            return;
        }
        for (PartnerRateProposal p : pending) {
            if (p.getTitle().equalsIgnoreCase(title)) {
                if (p.getPrice() == category.getServiceCharge()) return;
                p.supersede();
            }
        }
        if (pending.stream().anyMatch(p -> p.isPending() && !p.getTitle().equalsIgnoreCase(title))) return;
        proposals.save(new PartnerRateProposal(partner.getId(), title, "Standard service charge",
                category.getServiceCharge()));
    }

    /** Re-offers the standard charge to every partner of the category who has not approved a price yet. */
    @Transactional
    public void refreshCategoryOffers(String categoryId) {
        List<Sahayak> partners = sahayaks.findAll((root, q, cb) -> cb.equal(root.get("categoryId"), categoryId));
        for (Sahayak partner : partners) {
            offerDefaultCharge(partner);
        }
    }

    @Transactional
    public RatesDto list(String id) {
        Sahayak partner = lock(id);
        offerDefaultCharge(partner);
        proposals.flush();
        return new RatesDto(partner.getRates().stream().filter(SahayakRate::isPartnerApproved)
                .map(PartnerRateDto::from).toList(),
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

    /** Partner sets their own price for a service; it is approved immediately. */
    @Transactional
    public RatesDto setOwnPrice(String id, ProposalRequest request) {
        ProposalDto proposal = propose(id, request);
        return accept(id, proposal.id());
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
                .map(PartnerRateDto::from).toList(),
                proposals.findBySahayakIdAndStatusOrderByCreatedAtDesc(id, "PENDING")
                        .stream().map(ProposalDto::from).toList());
    }

    @Transactional
    public void deleteRate(String id, long rateId) {
        Sahayak partner = lock(id);
        SahayakRate rate = partner.getRates().stream()
                .filter(item -> item.getId() == rateId)
                .findFirst()
                .orElseThrow(() -> ApiException.notFound("Service not found"));
        String title = rate.getTitle();
        partner.getRates().remove(rate);
        rates.delete(rate);
        List<PartnerRateProposal> pending =
                proposals.findBySahayakIdAndStatusOrderByCreatedAtDesc(id, "PENDING");
        pending.stream()
                .filter(proposal -> proposal.getTitle().equalsIgnoreCase(title))
                .forEach(PartnerRateProposal::withdraw);
        Category category = partner.getCategoryId() == null
                ? null
                : categories.findById(partner.getCategoryId()).orElse(null);
        if (category != null && defaultTitle(category).equalsIgnoreCase(title)
                && pending.stream().noneMatch(proposal -> proposal.getTitle().equalsIgnoreCase(title))) {
            PartnerRateProposal withdrawn = new PartnerRateProposal(id, title, "", rate.getPrice());
            withdrawn.withdraw();
            proposals.save(withdrawn);
        }
    }

    @Transactional
    public void deleteProposal(String id, UUID proposalId) {
        lock(id);
        PartnerRateProposal proposal = proposals.findByIdAndSahayakId(proposalId, id)
                .orElseThrow(() -> ApiException.notFound("Service proposal not found"));
        if (!proposal.isPending()) {
            throw ApiException.conflict("Service proposal is no longer pending");
        }
        proposal.withdraw();
    }

    private Sahayak lock(String id) {
        return sahayaks.findForRateUpdate(id).orElseThrow(() -> ApiException.notFound("Listing not found"));
    }
}
