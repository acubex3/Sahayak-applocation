package com.sahayak.livejobs.web;

import com.sahayak.common.api.ApiResponse;
import com.sahayak.common.error.ApiException;
import com.sahayak.livejobs.service.JobCategoryAdminService;
import com.sahayak.livejobs.service.JobCategoryAdminService.ImportResult;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestHeader;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.util.List;

@RestController
@RequestMapping("/internal/v1/admin/live-job-categories")
public class InternalJobCategoryAdminController {
    private static final String HEADER = "X-Internal-Token";
    public record ImportRequest(List<String> names) {}

    private final JobCategoryAdminService categories;
    private final String internalToken;

    public InternalJobCategoryAdminController(JobCategoryAdminService categories,
                                               @Value("${sahayak.internal.token:}") String internalToken) {
        this.categories = categories;
        this.internalToken = internalToken;
    }

    @PostMapping("/import")
    public ApiResponse<ImportResult> importCategories(
            @RequestHeader(value = HEADER, required = false) String token,
            @RequestBody ImportRequest request) {
        requireInternalToken(token);
        return ApiResponse.ok(categories.importCategories(request.names()));
    }

    private void requireInternalToken(String provided) {
        if (internalToken == null || internalToken.isBlank() || provided == null
                || !MessageDigest.isEqual(internalToken.getBytes(StandardCharsets.UTF_8),
                provided.getBytes(StandardCharsets.UTF_8))) {
            throw ApiException.unauthorized("Invalid internal token");
        }
    }
}
