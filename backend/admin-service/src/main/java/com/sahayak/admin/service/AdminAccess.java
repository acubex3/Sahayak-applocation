package com.sahayak.admin.service;

import com.sahayak.admin.domain.AdminUser;
import com.sahayak.admin.domain.AdminWorkspace;
import com.sahayak.admin.repository.AdminUserRepository;
import com.sahayak.admin.security.AdminJwtService.AdminPrincipal;
import com.sahayak.common.error.ApiException;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;

import java.util.Arrays;

/** Loads the caller on every request so disabled accounts and workspace changes apply immediately. */
@Service
@RequiredArgsConstructor
public class AdminAccess {

    private final AdminUserRepository admins;

    public AdminUser require(AdminPrincipal principal, AdminWorkspace... allowed) {
        AdminUser admin = admins.findById(principal.id())
                .orElseThrow(() -> ApiException.unauthorized("Admin account no longer exists"));
        if (!admin.isActive()) {
            throw ApiException.unauthorized("This account has been disabled");
        }
        if (allowed.length > 0 && !Arrays.asList(allowed).contains(admin.workspaceRole())) {
            throw new ApiException(HttpStatus.FORBIDDEN, "Your workspace does not have access to this resource");
        }
        return admin;
    }
}
