package com.sahayak.admin.web;

import com.sahayak.admin.domain.AdminWorkspace;
import com.sahayak.admin.security.AdminJwtService.AdminPrincipal;
import com.sahayak.admin.service.AdminAccess;
import com.sahayak.admin.service.StaffService;
import com.sahayak.admin.service.StaffService.CreateStaffRequest;
import com.sahayak.admin.service.StaffService.StaffView;
import com.sahayak.admin.service.StaffService.StaffWithPassword;
import com.sahayak.admin.service.StaffService.UpdateStaffRequest;
import com.sahayak.common.api.ApiResponse;
import jakarta.validation.Valid;
import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;
import lombok.RequiredArgsConstructor;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.PatchMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;
import java.util.UUID;

@RestController
@RequestMapping("/api/v1/admin/staff")
@RequiredArgsConstructor
public class StaffController {

    public record CreateStaffBody(@NotBlank @Size(max = 120) String name,
                                  @NotBlank @Email @Size(max = 255) String email,
                                  @NotBlank String workspace) {
    }

    public record UpdateStaffBody(String workspace, String status) {
    }

    private final StaffService staff;
    private final AdminAccess access;

    @GetMapping
    public ApiResponse<List<StaffView>> list(@AuthenticationPrincipal AdminPrincipal admin) {
        access.require(admin, AdminWorkspace.SUPER_ADMIN);
        return ApiResponse.ok(staff.list());
    }

    @PostMapping
    public ApiResponse<StaffWithPassword> create(@AuthenticationPrincipal AdminPrincipal admin,
                                                 @Valid @RequestBody CreateStaffBody body) {
        access.require(admin, AdminWorkspace.SUPER_ADMIN);
        return ApiResponse.ok(staff.create(admin,
                new CreateStaffRequest(body.name(), body.email(), body.workspace())), "Staff account created");
    }

    @PatchMapping("/{id}")
    public ApiResponse<StaffView> update(@AuthenticationPrincipal AdminPrincipal admin,
                                         @PathVariable UUID id,
                                         @RequestBody UpdateStaffBody body) {
        access.require(admin, AdminWorkspace.SUPER_ADMIN);
        return ApiResponse.ok(staff.update(admin, id, new UpdateStaffRequest(body.workspace(), body.status())),
                "Staff account updated");
    }

    @DeleteMapping("/{id}")
    public ApiResponse<Void> delete(@AuthenticationPrincipal AdminPrincipal admin, @PathVariable UUID id) {
        access.require(admin, AdminWorkspace.SUPER_ADMIN);
        staff.delete(admin, id);
        return ApiResponse.ok(null, "Staff account deleted");
    }

    @PostMapping("/{id}/reset-password")
    public ApiResponse<StaffWithPassword> resetPassword(@AuthenticationPrincipal AdminPrincipal admin,
                                                        @PathVariable UUID id) {
        access.require(admin, AdminWorkspace.SUPER_ADMIN);
        return ApiResponse.ok(staff.resetPassword(admin, id), "Temporary password generated");
    }
}
