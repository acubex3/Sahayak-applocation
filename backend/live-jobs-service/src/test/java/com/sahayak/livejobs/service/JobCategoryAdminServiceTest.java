package com.sahayak.livejobs.service;

import com.sahayak.livejobs.domain.JobCategory;
import com.sahayak.livejobs.repository.JobCategoryRepository;
import com.sahayak.common.error.ApiException;
import org.junit.jupiter.api.Test;

import java.util.List;
import java.util.Optional;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.Mockito.*;

class JobCategoryAdminServiceTest {
    private final JobCategoryRepository categories = mock(JobCategoryRepository.class);
    private final JobCategoryAdminService service = new JobCategoryAdminService(categories);

    @Test
    void createsNewAndReactivatesMatchingCategories() {
        JobCategory existing = new JobCategory("plumber", "Old Name", 2);
        when(categories.findAllByOrderBySortOrderAsc()).thenReturn(List.of(existing));
        when(categories.findById("electrician")).thenReturn(Optional.empty());
        when(categories.findById("plumber")).thenReturn(Optional.of(existing));
        when(categories.save(any())).thenAnswer(invocation -> invocation.getArgument(0));

        var result = service.importCategories(List.of("Electrician", "Plumber"));

        assertThat(result.created()).isEqualTo(1);
        assertThat(result.updated()).isEqualTo(1);
        assertThat(result.categories()).extracting("name").containsExactly("Electrician", "Plumber");
    }

    @Test
    void rejectsNamesThatCannotBecomeCategoryIdentifiers() {
        assertThatThrownBy(() -> service.importCategories(List.of(" -- ")))
                .isInstanceOf(ApiException.class)
                .hasMessageContaining("letters or numbers");
    }
}
