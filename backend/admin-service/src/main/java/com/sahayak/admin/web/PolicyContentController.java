package com.sahayak.admin.web;

import com.sahayak.admin.domain.AdminWorkspace;
import com.sahayak.admin.domain.AdminActivity;
import com.sahayak.admin.repository.AdminActivityRepository;
import com.sahayak.admin.security.AdminJwtService.AdminPrincipal;
import com.sahayak.admin.service.AdminAccess;
import com.sahayak.admin.service.PolicyContentService;
import com.sahayak.admin.service.PolicyContentService.Document;
import com.sahayak.admin.service.PolicyContentService.PublishedDocument;
import com.sahayak.admin.service.PolicyFileImportService;
import com.sahayak.admin.service.PolicyFileImportService.ImportedFile;
import com.sahayak.common.api.ApiResponse;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.multipart.MultipartFile;
import org.springframework.http.MediaType;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;

@RestController
@RequestMapping("/api/v1")
public class PolicyContentController {
    public record SaveRequest(@NotBlank @Size(max = 160) String title,
                             @Size(max = 200000) String content, boolean publish) {}

    private final PolicyContentService policies;
    private final PolicyFileImportService imports;
    private final AdminAccess access;
    private final AdminActivityRepository activity;

    public PolicyContentController(PolicyContentService policies, PolicyFileImportService imports, AdminAccess access,
                                   AdminActivityRepository activity) {
        this.policies = policies;
        this.imports = imports;
        this.access = access;
        this.activity = activity;
    }

    @GetMapping("/admin/content-policies")
    public ApiResponse<List<Document>> listAdmin(@AuthenticationPrincipal AdminPrincipal admin) {
        access.require(admin, AdminWorkspace.SUPER_ADMIN);
        return ApiResponse.ok(policies.listAdmin());
    }

    @PostMapping("/admin/content-policies")
    public ApiResponse<Document> create(@AuthenticationPrincipal AdminPrincipal admin,
                                        @Valid @RequestBody SaveRequest body) {
        access.require(admin, AdminWorkspace.SUPER_ADMIN);
        Document created = policies.create(body.title(), body.content());
        activity.save(new AdminActivity(admin.id(), admin.email(), "POLICY_CREATED", "POLICY", created.id(),
                created.title()));
        return ApiResponse.ok(created, "Policy draft created");
    }

    @PutMapping("/admin/content-policies/{id}")
    public ApiResponse<Document> save(@AuthenticationPrincipal AdminPrincipal admin,
                                      @PathVariable String id, @Valid @RequestBody SaveRequest body) {
        access.require(admin, AdminWorkspace.SUPER_ADMIN);
        Document saved = policies.save(id, body.title(), body.content(), body.publish());
        activity.save(new AdminActivity(admin.id(), admin.email(),
                body.publish() ? "POLICY_PUBLISHED" : "POLICY_DRAFT_SAVED", "POLICY", id, saved.title()));
        return ApiResponse.ok(saved,
                body.publish() ? "Policy published" : "Policy draft saved");
    }

    @PostMapping(value = "/admin/content-policies/{id}/import", consumes = MediaType.MULTIPART_FORM_DATA_VALUE)
    public ApiResponse<ImportedFile> importFile(@AuthenticationPrincipal AdminPrincipal admin,
                                                @PathVariable String id,
                                                @RequestParam("file") MultipartFile file) {
        access.require(admin, AdminWorkspace.SUPER_ADMIN);
        policies.requireExists(id);
        return ApiResponse.ok(imports.extract(file));
    }

    @GetMapping("/content-policies")
    public ApiResponse<List<PublishedDocument>> listPublished() {
        return ApiResponse.ok(policies.listPublished());
    }
}
