package com.sahayak.admin.service;

import com.sahayak.admin.domain.AdminUser;
import com.sahayak.admin.repository.AdminUserRepository;
import com.sahayak.admin.security.AdminJwtService;
import com.sahayak.common.error.ApiException;
import lombok.RequiredArgsConstructor;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Instant;
import java.util.Locale;

@Service
@RequiredArgsConstructor
public class AdminAuthService {

    public record LoginResult(String accessToken, long expiresIn, AdminUser admin) {
    }

    private final AdminUserRepository admins;
    private final AdminJwtService jwt;
    private final PasswordEncoder passwordEncoder;

    @Transactional
    public LoginResult login(String email, String password) {
        AdminUser admin = admins.findByEmail(email.trim().toLowerCase(Locale.ROOT))
                .filter(a -> passwordEncoder.matches(password, a.getPasswordHash()))
                .orElseThrow(() -> ApiException.unauthorized("Invalid email or password"));
        if (!admin.isActive()) {
            throw ApiException.unauthorized("This account has been disabled");
        }
        admin.recordLogin(Instant.now());
        return new LoginResult(jwt.issue(admin.getId(), admin.getEmail()), jwt.expiresInSeconds(), admin);
    }

    public AdminUser currentAdmin(AdminJwtService.AdminPrincipal principal) {
        AdminUser admin = admins.findById(principal.id())
                .orElseThrow(() -> ApiException.unauthorized("Admin account no longer exists"));
        if (!admin.isActive()) {
            throw ApiException.unauthorized("This account has been disabled");
        }
        return admin;
    }
}
