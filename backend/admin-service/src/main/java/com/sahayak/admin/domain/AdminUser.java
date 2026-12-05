package com.sahayak.admin.domain;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import lombok.AccessLevel;
import lombok.Getter;
import lombok.NoArgsConstructor;

import java.time.Instant;
import java.util.UUID;

@Entity
@Table(name = "admin_users")
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class AdminUser {

    public static final String STATUS_ACTIVE = "ACTIVE";
    public static final String STATUS_INACTIVE = "INACTIVE";

    @Id
    private UUID id;

    @Column(nullable = false, unique = true)
    private String email;

    @Column(nullable = false)
    private String name;

    @Column(name = "password_hash", nullable = false)
    private String passwordHash;

    @Column(nullable = false)
    private String workspace;

    @Column(nullable = false)
    private String status;

    @Column(name = "created_by")
    private UUID createdBy;

    @Column(name = "last_login_at")
    private Instant lastLoginAt;

    @Column(name = "created_at", nullable = false)
    private Instant createdAt;

    public AdminUser(String email, String name, String passwordHash, AdminWorkspace workspace, UUID createdBy) {
        this.id = UUID.randomUUID();
        this.email = email;
        this.name = name;
        this.passwordHash = passwordHash;
        this.workspace = workspace.wire();
        this.status = STATUS_ACTIVE;
        this.createdBy = createdBy;
        this.createdAt = Instant.now();
    }

    public AdminWorkspace workspaceRole() {
        return AdminWorkspace.fromWire(workspace);
    }

    public boolean isActive() {
        return STATUS_ACTIVE.equals(status);
    }

    public void changeWorkspace(AdminWorkspace next) {
        this.workspace = next.wire();
    }

    public void changeStatus(String next) {
        this.status = next;
    }

    public void replacePasswordHash(String hash) {
        this.passwordHash = hash;
    }

    public void recordLogin(Instant at) {
        this.lastLoginAt = at;
    }
}
