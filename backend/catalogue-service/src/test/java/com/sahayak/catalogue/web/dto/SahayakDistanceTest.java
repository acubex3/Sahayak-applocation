package com.sahayak.catalogue.web.dto;

import com.sahayak.catalogue.domain.Sahayak;
import com.sahayak.catalogue.web.dto.CatalogueDtos.SahayakSummaryDto;
import org.junit.jupiter.api.Test;

import static org.assertj.core.api.Assertions.assertThat;

class SahayakDistanceTest {
    private final Sahayak partner = new Sahayak("p1", "Partner", "electrician", 0, 12.9716, 77.5946);

    @Test
    void distanceAndArrivalComeFromViewerCoordinates() {
        SahayakSummaryDto dto = SahayakSummaryDto.from(partner, 12.9352, 77.6245);

        assertThat(dto.distanceKm().doubleValue()).isBetween(4.5, 5.5);
        assertThat(dto.etaMinutes()).isGreaterThan(10);
    }

    @Test
    void distanceStaysUnknownWithoutViewerCoordinates() {
        SahayakSummaryDto dto = SahayakSummaryDto.from(partner, null, null);

        assertThat(dto.distanceKm().signum()).isZero();
        assertThat(dto.etaMinutes()).isEqualTo(30);
    }
}
