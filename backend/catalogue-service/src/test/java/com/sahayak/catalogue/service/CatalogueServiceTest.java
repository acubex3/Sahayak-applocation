package com.sahayak.catalogue.service;

import com.sahayak.catalogue.domain.ListingStatus;
import com.sahayak.catalogue.domain.Sahayak;
import com.sahayak.catalogue.repository.CategoryRepository;
import com.sahayak.catalogue.repository.SahayakRepository;
import com.sahayak.catalogue.repository.SahayakReviewRepository;
import com.sahayak.common.error.ApiException;
import org.junit.jupiter.api.Test;

import java.util.Optional;

import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.when;

class CatalogueServiceTest {

    @Test
    void deletedPartnerListingIsHiddenFromDetails() {
        Sahayak sahayak = new Sahayak("partner-id", "Partner", "electrical", 500, null, null);
        sahayak.accept();
        SahayakRepository sahayaks = mock(SahayakRepository.class);
        when(sahayaks.findById("partner-id")).thenReturn(Optional.of(sahayak));
        CatalogueService service = new CatalogueService(
                mock(CategoryRepository.class),
                sahayaks,
                mock(SahayakReviewRepository.class));

        service.deletePartnerListing("partner-id");

        assertEquals(ListingStatus.DELETED, sahayak.getListingStatus());
        assertFalse(sahayak.isListed());
        assertThrows(ApiException.class, () -> service.sahayakDetails("partner-id", null, null));
    }
}
