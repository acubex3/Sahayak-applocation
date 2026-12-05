package com.sahayak.admin.web;

import com.sahayak.admin.domain.AdminUser;
import com.sahayak.admin.security.AdminJwtService.AdminPrincipal;
import com.sahayak.admin.service.AdminAuthService;
import com.sahayak.common.api.ApiResponse;
import jakarta.validation.Valid;
import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.NotBlank;
import lombok.RequiredArgsConstructor;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.util.Map;
import java.util.UUID;

@RestController
@RequestMapping("/api/v1/admin/auth")
@RequiredArgsConstructor
public class AdminAuthController {

    public record LoginRequest(@NotBlank @Email String email, @NotBlank String password) {
    }

    public record AdminView(UUID id, String email, String name, String workspace) {
        static AdminView from(AdminUser admin) {
            return new AdminView(admin.getId(), admin.getEmail(), admin.getName(), admin.getWorkspace());
        }
    }

    private final AdminAuthService auth;

    @PostMapping("/login")
    public ApiResponse<Map<String, Object>> login(@Valid @RequestBody LoginRequest request) {
        AdminAuthService.LoginResult result = auth.login(request.email(), request.password());
        return ApiResponse.ok(Map.of(
                "accessToken", result.accessToken(),
                "expiresIn", result.expiresIn(),
                "admin", AdminView.from(result.admin())));
    }

    @GetMapping("/me")
    public ApiResponse<AdminView> me(@AuthenticationPrincipal AdminPrincipal principal) {
        return ApiResponse.ok(AdminView.from(auth.currentAdmin(principal)));
    }
}
