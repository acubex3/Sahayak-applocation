package com.sahayak.admin.service;

import com.sahayak.admin.domain.AdminActivity;
import com.sahayak.admin.domain.AdminUser;
import com.sahayak.admin.domain.AdminWorkspace;
import com.sahayak.admin.repository.AdminActivityRepository;
import com.sahayak.admin.repository.AdminUserRepository;
import com.sahayak.admin.security.AdminJwtService.AdminPrincipal;
import com.sahayak.common.error.ApiException;
import lombok.RequiredArgsConstructor;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.security.SecureRandom;
import java.time.Instant;
import java.util.List;
import java.util.Locale;
import java.util.UUID;

@Service
@RequiredArgsConstructor
public class StaffService {

    public static final String ACTION_STAFF_CREATED = "STAFF_CREATED";
    public static final String ACTION_STAFF_UPDATED = "STAFF_UPDATED";
    public static final String ACTION_STAFF_PASSWORD_RESET = "STAFF_PASSWORD_RESET";
    public static final String ACTION_STAFF_DELETED = "STAFF_DELETED";
    private static final String TARGET_STAFF = "STAFF";
    private static final String TEMP_ALPHABET = "ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnpqrstuvwxyz23456789";
    private static final int TEMP_PASSWORD_LENGTH = 14;

    private final SecureRandom random = new SecureRandom();
    private final AdminUserRepository admins;
    private final AdminActivityRepository activity;
    private final PasswordEncoder passwordEncoder;

    public record StaffView(UUID id, String name, String email, String workspace, String status,
                            Instant lastLoginAt, Instant createdAt, boolean primaryOwner) {
    }

    /** The temporary password is returned once, at creation or reset. It is never stored in plain text. */
    public record StaffWithPassword(StaffView staff, String temporaryPassword) {
    }

    public record CreateStaffRequest(String name, String email, String workspace) {
    }

    public record UpdateStaffRequest(String workspace, String status) {
    }

    public List<StaffView> list() {
        List<AdminUser> all = admins.findAllByOrderByCreatedAtAsc();
        UUID primaryId = all.stream()
                .filter(a -> AdminWorkspace.SUPER_ADMIN.wire().equals(a.getWorkspace()))
                .findFirst()
                .map(AdminUser::getId)
                .orElse(null);
        return all.stream().map(a -> view(a, a.getId().equals(primaryId))).toList();
    }

    @Transactional
    public StaffWithPassword create(AdminPrincipal actor, CreateStaffRequest request) {
        String name = requireText(request.name(), "Name is required");
        String email = requireText(request.email(), "Email is required").toLowerCase(Locale.ROOT);
        AdminWorkspace workspace = AdminWorkspace.fromWire(requireText(request.workspace(), "Workspace is required"));
        if (admins.existsByEmail(email)) {
            throw ApiException.conflict("A staff account with this email already exists");
        }
        String temporary = temporaryPassword();
        AdminUser created = admins.save(new AdminUser(email, name, passwordEncoder.encode(temporary),
                workspace, actor.id()));
        record(actor, ACTION_STAFF_CREATED, created, workspace.wire());
        return new StaffWithPassword(view(created, false), temporary);
    }

    @Transactional
    public StaffView update(AdminPrincipal actor, UUID staffId, UpdateStaffRequest request) {
        AdminUser target = find(staffId);
        AdminWorkspace nextWorkspace = request.workspace() == null
                ? target.workspaceRole()
                : AdminWorkspace.fromWire(request.workspace());
        String nextStatus = request.status() == null ? target.getStatus() : normalizeStatus(request.status());

        boolean losesSuperAdmin = target.workspaceRole() == AdminWorkspace.SUPER_ADMIN && target.isActive()
                && (nextWorkspace != AdminWorkspace.SUPER_ADMIN || !AdminUser.STATUS_ACTIVE.equals(nextStatus));
        boolean changes = nextWorkspace != target.workspaceRole() || !nextStatus.equals(target.getStatus());
        if (target.getId().equals(actor.id()) && changes) {
            throw ApiException.badRequest("You cannot change your own workspace or status");
        }
        if (losesSuperAdmin && admins.countByWorkspaceAndStatus(AdminWorkspace.SUPER_ADMIN.wire(),
                AdminUser.STATUS_ACTIVE) <= 1) {
            throw ApiException.badRequest("At least one active Super Admin is required");
        }

        target.changeWorkspace(nextWorkspace);
        target.changeStatus(nextStatus);
        record(actor, ACTION_STAFF_UPDATED, target,
                nextWorkspace.wire() + " / " + nextStatus);
        return view(target, false);
    }

    @Transactional
    public StaffWithPassword resetPassword(AdminPrincipal actor, UUID staffId) {
        AdminUser target = find(staffId);
        String temporary = temporaryPassword();
        target.replacePasswordHash(passwordEncoder.encode(temporary));
        record(actor, ACTION_STAFF_PASSWORD_RESET, target, null);
        return new StaffWithPassword(view(target, false), temporary);
    }

    @Transactional
    public void delete(AdminPrincipal actor, UUID staffId) {
        AdminUser target = find(staffId);
        if (target.getId().equals(actor.id())) {
            throw ApiException.badRequest("You cannot delete your own staff account");
        }
        if (target.isActive() && target.workspaceRole() == AdminWorkspace.SUPER_ADMIN
                && admins.countByWorkspaceAndStatus(AdminWorkspace.SUPER_ADMIN.wire(),
                AdminUser.STATUS_ACTIVE) <= 1) {
            throw ApiException.badRequest("At least one active Super Admin is required");
        }
        activity.save(new AdminActivity(actor.id(), actor.email(), ACTION_STAFF_DELETED, TARGET_STAFF,
                target.getId().toString(), target.getEmail()));
        admins.delete(target);
    }

    private AdminUser find(UUID staffId) {
        return admins.findById(staffId).orElseThrow(() -> ApiException.notFound("Staff account not found"));
    }

    private static String normalizeStatus(String status) {
        String normalized = status.trim().toUpperCase(Locale.ROOT);
        if (!AdminUser.STATUS_ACTIVE.equals(normalized) && !AdminUser.STATUS_INACTIVE.equals(normalized)) {
            throw ApiException.badRequest("status must be ACTIVE or INACTIVE");
        }
        return normalized;
    }

    private static String requireText(String value, String message) {
        if (value == null || value.isBlank()) {
            throw ApiException.badRequest(message);
        }
        return value.trim();
    }

    private String temporaryPassword() {
        StringBuilder sb = new StringBuilder(TEMP_PASSWORD_LENGTH);
        for (int i = 0; i < TEMP_PASSWORD_LENGTH; i++) {
            sb.append(TEMP_ALPHABET.charAt(random.nextInt(TEMP_ALPHABET.length())));
        }
        return sb.toString();
    }

    private static StaffView view(AdminUser a, boolean primaryOwner) {
        return new StaffView(a.getId(), a.getName(), a.getEmail(), a.getWorkspace(), a.getStatus(),
                a.getLastLoginAt(), a.getCreatedAt(), primaryOwner);
    }

    private void record(AdminPrincipal actor, String action, AdminUser target, String details) {
        activity.save(new AdminActivity(actor.id(), actor.email(), action, TARGET_STAFF,
                target.getId().toString(), details == null ? target.getEmail() : details));
    }
}
