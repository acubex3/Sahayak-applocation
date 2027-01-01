package com.sahayak.admin.web;

import com.sahayak.admin.domain.AdminWorkspace;
import com.sahayak.admin.repository.AdminActivityRepository;
import com.sahayak.admin.service.AdminAccess;
import com.sahayak.admin.service.PolicyContentService;
import com.sahayak.admin.service.PolicyFileImportService;
import com.sahayak.common.error.ApiException;
import org.junit.jupiter.api.Test;
import org.springframework.mock.web.MockMultipartFile;

import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.Mockito.*;

class PolicyContentControllerTest {
    @Test
    void fileImportIsRestrictedToSuperAdminsAndValidatesThePolicyId() {
        var policies = mock(PolicyContentService.class);
        var imports = mock(PolicyFileImportService.class);
        var access = mock(AdminAccess.class);
        var controller = new PolicyContentController(policies, imports, access,
                mock(AdminActivityRepository.class));
        var file = new MockMultipartFile("file", "policy.txt", "text/plain", "content".getBytes());

        doThrow(new ApiException(org.springframework.http.HttpStatus.FORBIDDEN, "Forbidden"))
                .when(access).require(null, AdminWorkspace.SUPER_ADMIN);
        assertThatThrownBy(() -> controller.importFile(null, "policy-id", file))
                .isInstanceOf(ApiException.class);
        verifyNoInteractions(policies, imports);

        reset(access);
        controller.importFile(null, "policy-id", file);
        verify(access).require(null, AdminWorkspace.SUPER_ADMIN);
        verify(policies).requireExists("policy-id");
        verify(imports).extract(file);
    }
}
