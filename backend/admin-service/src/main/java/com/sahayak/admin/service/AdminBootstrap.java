package com.sahayak.admin.service;

import com.sahayak.admin.domain.AdminUser;
import com.sahayak.admin.domain.AdminWorkspace;
import com.sahayak.admin.repository.AdminUserRepository;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.context.event.ApplicationReadyEvent;
import org.springframework.context.event.EventListener;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Component;

import java.util.Locale;

/** Creates the first admin from env vars when the admin table is empty. */
@Slf4j
@Component
@RequiredArgsConstructor
public class AdminBootstrap {

    private static final int MIN_PASSWORD_LENGTH = 10;

    private final AdminUserRepository admins;
    private final PasswordEncoder passwordEncoder;

    @Value("${sahayak.bootstrap.email}")
    private String email;

    @Value("${sahayak.bootstrap.password}")
    private String password;

    @Value("${sahayak.bootstrap.name}")
    private String name;

    @EventListener(ApplicationReadyEvent.class)
    public void createFirstAdmin() {
        if (admins.count() > 0 || email.isBlank() || password.isBlank()) {
            return;
        }
        if (password.length() < MIN_PASSWORD_LENGTH) {
            throw new IllegalStateException("ADMIN_BOOTSTRAP_PASSWORD must be at least " + MIN_PASSWORD_LENGTH + " characters");
        }
        admins.save(new AdminUser(email.trim().toLowerCase(Locale.ROOT), name,
                passwordEncoder.encode(password), AdminWorkspace.SUPER_ADMIN, null));
        log.info("Bootstrap admin created for {}", email);
    }
}
