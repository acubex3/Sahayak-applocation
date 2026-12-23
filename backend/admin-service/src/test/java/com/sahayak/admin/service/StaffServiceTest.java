package com.sahayak.admin.service;

import com.sahayak.admin.domain.AdminUser;
import com.sahayak.admin.domain.AdminWorkspace;
import com.sahayak.admin.repository.AdminActivityRepository;
import com.sahayak.admin.repository.AdminUserRepository;
import com.sahayak.admin.security.AdminJwtService.AdminPrincipal;
import com.sahayak.common.error.ApiException;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.security.crypto.password.PasswordEncoder;

import java.util.Optional;
import java.util.UUID;

import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.Mockito.*;

@ExtendWith(MockitoExtension.class)
class StaffServiceTest {
    @Mock AdminUserRepository admins;
    @Mock AdminActivityRepository activity;
    @Mock PasswordEncoder passwordEncoder;
    @InjectMocks StaffService service;

    @Test
    void deletesRegularStaffAndRecordsAuditActivity() {
        UUID actorId = UUID.randomUUID();
        AdminPrincipal actor = new AdminPrincipal(actorId, "root@example.com");
        AdminUser target = new AdminUser("staff@example.com", "Staff", "hash",
                AdminWorkspace.HELP_SUPPORT, actorId);
        when(admins.findById(target.getId())).thenReturn(Optional.of(target));

        service.delete(actor, target.getId());

        verify(activity).save(argThat(entry -> StaffService.ACTION_STAFF_DELETED.equals(entry.getAction())));
        verify(admins).delete(target);
    }

    @Test
    void preventsDeletingTheLastActiveSuperAdmin() {
        UUID actorId = UUID.randomUUID();
        AdminPrincipal actor = new AdminPrincipal(actorId, "root@example.com");
        AdminUser target = new AdminUser("other-root@example.com", "Other Root", "hash",
                AdminWorkspace.SUPER_ADMIN, actorId);
        when(admins.findById(target.getId())).thenReturn(Optional.of(target));
        when(admins.countByWorkspaceAndStatus(AdminWorkspace.SUPER_ADMIN.wire(), AdminUser.STATUS_ACTIVE))
                .thenReturn(1L);

        assertThatThrownBy(() -> service.delete(actor, target.getId()))
                .isInstanceOf(ApiException.class)
                .hasMessageContaining("At least one active Super Admin");
        verify(admins, never()).delete(any());
    }
}
