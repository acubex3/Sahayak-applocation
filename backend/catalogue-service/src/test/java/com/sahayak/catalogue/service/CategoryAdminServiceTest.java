package com.sahayak.catalogue.service;

import com.sahayak.catalogue.domain.Category;
import com.sahayak.catalogue.repository.CategoryRepository;
import com.sahayak.catalogue.repository.SahayakRepository;
import org.junit.jupiter.api.Test;

import java.util.List;
import java.util.Optional;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

class CategoryAdminServiceTest {

    private final CategoryRepository categories = mock(CategoryRepository.class);
    private final SahayakRepository sahayaks = mock(SahayakRepository.class);
    private final PartnerRateService rates = mock(PartnerRateService.class);
    private final CategoryAdminService service =
            new CategoryAdminService(categories, sahayaks, rates);

    @Test
    void createsCategoryWithNormalizedIdAndPersistedMetadata() {
        when(categories.save(any(Category.class))).thenAnswer(invocation -> invocation.getArgument(0));

        var created = service.create("Roof Repair", "Roofing services", List.of("Leak repair"));

        assertThat(created.id()).isEqualTo("roof-repair");
        assertThat(created.description()).isEqualTo("Roofing services");
        assertThat(created.subcategories()).containsExactly("Leak repair");
        assertThat(created.active()).isTrue();
    }

    @Test
    void rejectsDuplicateCategoryInsteadOfOverwritingIt() {
        when(categories.existsById("plumber")).thenReturn(true);

        assertThatThrownBy(() -> service.create("Plumber", "", List.of()))
                .hasMessageContaining("already exists");
    }

    @Test
    void deactivatesCategoryWithoutDeletingHistoricalCategoryRecord() {
        Category category = new Category("plumber", "Plumber", 1, "", List.of());
        when(categories.findById("plumber")).thenReturn(Optional.of(category));

        var updated = service.updateActive("plumber", false);

        assertThat(updated.active()).isFalse();
        verify(categories).flush();
    }
}
