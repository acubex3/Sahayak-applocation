package com.sahayak.admin.web;

import com.sahayak.admin.domain.AdminWorkspace;
import com.sahayak.admin.security.AdminJwtService.AdminPrincipal;
import com.sahayak.admin.service.AdminAccess;
import com.sahayak.admin.service.CustomerAdminService;
import com.sahayak.admin.service.CustomerAdminService.CustomerNoteView;
import com.sahayak.admin.service.CustomerAdminService.CustomerView;
import com.sahayak.common.api.ApiResponse;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;
import lombok.RequiredArgsConstructor;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PatchMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;
import java.util.UUID;

@RestController
@RequestMapping("/api/v1/admin/customers")
@RequiredArgsConstructor
public class CustomerAdminController {

    private static final AdminWorkspace[] CUSTOMER_WORKSPACES = {
            AdminWorkspace.SUPER_ADMIN, AdminWorkspace.CRM
    };

    public record NoteRequest(@NotBlank @Size(max = 2000) String content) {
    }

    public record CredentialsRequest(@Size(max = 32) String mobile, @Size(max = 72) String password) {
    }
    public record CreateRequest(@NotBlank @Size(max = 120) String name,
                                @NotBlank @Size(max = 32) String mobile,
                                @NotBlank @Size(max = 255) String email,
                                @NotBlank @Size(max = 72) String password,
                                @Size(max = 255) String address) {}
    public record ProfileRequest(@NotBlank @Size(max = 120) String name,
                                 @NotBlank @Size(max = 255) String email,
                                 @Size(max = 255) String address) {}

    private final CustomerAdminService customers;
    private final AdminAccess access;

    @PostMapping
    public ApiResponse<CustomerView> create(@AuthenticationPrincipal AdminPrincipal admin,
                                            @Valid @RequestBody CreateRequest request) {
        access.require(admin, AdminWorkspace.SUPER_ADMIN);
        return ApiResponse.ok(customers.create(admin, new CustomerAdminService.CreateCustomerRequest(
                request.name(), request.mobile(), request.email(), request.password(), request.address())),
                "Customer account created; mobile verification is required");
    }

    @GetMapping
    public ApiResponse<List<CustomerView>> list(@AuthenticationPrincipal AdminPrincipal admin) {
        access.require(admin, CUSTOMER_WORKSPACES);
        return ApiResponse.ok(customers.list());
    }

    @GetMapping("/{id}")
    public ApiResponse<CustomerView> get(@AuthenticationPrincipal AdminPrincipal admin,
                                         @PathVariable UUID id) {
        access.require(admin, CUSTOMER_WORKSPACES);
        return ApiResponse.ok(customers.get(id));
    }

    @PostMapping("/{id}/notes")
    public ApiResponse<CustomerNoteView> addNote(@AuthenticationPrincipal AdminPrincipal admin,
                                                 @PathVariable UUID id,
                                                 @Valid @RequestBody NoteRequest request) {
        access.require(admin, CUSTOMER_WORKSPACES);
        return ApiResponse.ok(customers.addNote(admin, id, request.content()), "Internal note saved");
    }

    @PatchMapping("/{id}/credentials")
    public ApiResponse<CustomerView> updateCredentials(@AuthenticationPrincipal AdminPrincipal admin,
                                                      @PathVariable UUID id,
                                                      @Valid @RequestBody CredentialsRequest request) {
        access.require(admin, AdminWorkspace.SUPER_ADMIN);
        return ApiResponse.ok(customers.updateCredentials(admin, id, request.mobile(), request.password()),
                "Customer credentials updated");
    }

    @org.springframework.web.bind.annotation.PutMapping("/{id}/profile")
    public ApiResponse<CustomerView> updateProfile(@AuthenticationPrincipal AdminPrincipal admin,
                                                   @PathVariable UUID id,
                                                   @Valid @RequestBody ProfileRequest request) {
        access.require(admin, AdminWorkspace.SUPER_ADMIN);
        return ApiResponse.ok(customers.updateProfile(admin, id, request.name(), request.email(),
                request.address()), "Customer profile updated");
    }

    @DeleteMapping("/{id}")
    public ResponseEntity<Void> erase(@AuthenticationPrincipal AdminPrincipal admin, @PathVariable UUID id) {
        access.require(admin, AdminWorkspace.SUPER_ADMIN);
        customers.erase(admin, id);
        return ResponseEntity.noContent().build();
    }
}
