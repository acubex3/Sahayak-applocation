package com.sahayak.livejobs.service;

import com.sahayak.livejobs.domain.JobCategory;
import com.sahayak.livejobs.repository.JobCategoryRepository;
import com.sahayak.livejobs.web.dto.LiveJobDtos.CategoryDto;
import com.sahayak.common.error.ApiException;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;

@Service
public class JobCategoryAdminService {
    public record ImportResult(int created, int updated, int total, List<CategoryDto> categories) {}

    private final JobCategoryRepository categories;

    public JobCategoryAdminService(JobCategoryRepository categories) {
        this.categories = categories;
    }

    @Transactional
    public ImportResult importCategories(List<String> suppliedNames) {
        if (suppliedNames == null || suppliedNames.isEmpty() || suppliedNames.size() > 500) {
            throw ApiException.badRequest("Import between 1 and 500 category names");
        }
        Map<String, String> unique = new LinkedHashMap<>();
        for (String supplied : suppliedNames) {
            if (supplied == null || supplied.isBlank() || supplied.trim().length() > 120) {
                throw ApiException.badRequest("Category names must contain 1 to 120 characters");
            }
            String name = supplied.trim();
            String id = slug(name);
            if (id.isBlank()) throw ApiException.badRequest("Category names must contain letters or numbers");
            unique.putIfAbsent(id, name);
        }
        if (unique.isEmpty()) throw ApiException.badRequest("Import at least one category");

        int nextOrder = categories.findAllByOrderBySortOrderAsc().stream()
                .mapToInt(JobCategory::getSortOrder).max().orElse(0) + 1;
        int created = 0;
        int updated = 0;
        List<JobCategory> saved = new ArrayList<>();
        for (Map.Entry<String, String> item : unique.entrySet()) {
            JobCategory category = categories.findById(item.getKey()).orElse(null);
            if (category == null) {
                category = new JobCategory(item.getKey(), item.getValue(), nextOrder++);
                created++;
            } else {
                category.updateName(item.getValue());
                updated++;
            }
            saved.add(categories.save(category));
        }
        List<CategoryDto> result = saved.stream()
                .map(category -> new CategoryDto(category.getId(), category.getName())).toList();
        return new ImportResult(created, updated, result.size(), result);
    }

    private static String slug(String name) {
        return name.toLowerCase(Locale.ROOT).replaceAll("[^a-z0-9]+", "-")
                .replaceAll("(^-+|-+$)", "");
    }
}
