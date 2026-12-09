package com.sahayak.catalogue.service;

import com.sahayak.catalogue.domain.PartnerRateProposal;
import com.sahayak.catalogue.domain.Sahayak;
import com.sahayak.catalogue.domain.SahayakRate;
import com.sahayak.catalogue.repository.PartnerRateProposalRepository;
import com.sahayak.catalogue.repository.SahayakRateRepository;
import com.sahayak.catalogue.repository.SahayakRepository;
import com.sahayak.catalogue.web.dto.CatalogueDtos.SahayakDetailDto;
import com.sahayak.common.error.ApiException;
import org.junit.jupiter.api.Test;

import java.util.List;
import java.util.Optional;
import java.util.UUID;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.*;

class PartnerRateServiceTest {
    @Test
    void rateIsOnlyPublishedAfterPartnerApprovesAndStaleProposalsCannotBeAccepted() {
        Sahayak partner = new Sahayak("partner", "Partner", "electrician", 0, null, null);
        SahayakRepository sahayaks = mock(SahayakRepository.class);
        SahayakRateRepository rates = mock(SahayakRateRepository.class);
        PartnerRateProposalRepository proposals = mock(PartnerRateProposalRepository.class);
        when(sahayaks.findForRateUpdate("partner")).thenReturn(Optional.of(partner));
        when(proposals.findBySahayakIdAndStatusOrderByCreatedAtDesc("partner", "PENDING"))
                .thenReturn(List.of());
        when(proposals.save(any(PartnerRateProposal.class))).thenAnswer(i -> i.getArgument(0));
        PartnerRateService service = new PartnerRateService(sahayaks, rates, proposals);

        var proposed = service.propose("partner", new PartnerRateService.ProposalRequest("Repair", "", 500));
        assertThat(SahayakDetailDto.from(partner).rates()).isEmpty();
        PartnerRateProposal entity = new PartnerRateProposal("partner", "Repair", "", 500);
        when(proposals.findByIdAndSahayakId(proposed.id(), "partner")).thenReturn(Optional.of(entity));
        service.accept("partner", proposed.id());
        assertThat(SahayakDetailDto.from(partner).rates()).singleElement()
                .satisfies(rate -> assertThat(rate.price()).isEqualTo(500));
        assertThatThrownBy(() -> service.accept("partner", proposed.id())).isInstanceOf(ApiException.class);
        assertThatThrownBy(() -> service.accept("another", UUID.randomUUID())).isInstanceOf(ApiException.class);
    }

    @Test
    void newProposalSupersedesOlderProposalOfSameService() {
        SahayakRepository sahayaks = mock(SahayakRepository.class);
        PartnerRateProposalRepository proposals = mock(PartnerRateProposalRepository.class);
        Sahayak partner = new Sahayak("partner", "Partner", "electrician", 0, null, null);
        PartnerRateProposal previous = new PartnerRateProposal("partner", "Repair", "", 500);
        when(sahayaks.findForRateUpdate("partner")).thenReturn(Optional.of(partner));
        when(proposals.findBySahayakIdAndStatusOrderByCreatedAtDesc("partner", "PENDING"))
                .thenReturn(List.of(previous));
        when(proposals.save(any(PartnerRateProposal.class))).thenAnswer(i -> i.getArgument(0));
        var service = new PartnerRateService(sahayaks, mock(SahayakRateRepository.class), proposals);
        service.propose("partner", new PartnerRateService.ProposalRequest("repair", "", 600));
        assertThat(previous.getStatus()).isEqualTo("SUPERSEDED");
    }
}
