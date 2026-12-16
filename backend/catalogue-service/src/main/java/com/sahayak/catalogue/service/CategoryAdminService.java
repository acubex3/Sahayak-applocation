package com.sahayak.catalogue.service;

import com.sahayak.catalogue.domain.Category;
import com.sahayak.catalogue.repository.CategoryRepository;
import com.sahayak.catalogue.repository.SahayakRepository;
import com.sahayak.common.error.ApiException;
import org.springframework.data.domain.Sort;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;
import java.util.Locale;

/** Lets admins review categories and change the standard service charge offered to partners. */
@Service
public class CategoryAdminService {

    public record AdminCategoryDto(String id, String name, boolean active, int serviceCharge,
                                   long partners, int sortOrder, String description,
                                   List<String> subcategories) {}

    private final CategoryRepository categories;
    private final SahayakRepository sahayaks;
    private final PartnerRateService rates;

    public CategoryAdminService(CategoryRepository categories, SahayakRepository sahayaks,
                                PartnerRateService rates) {
        this.categories = categories;
        this.sahayaks = sahayaks;
        this.rates = rates;
    }

    @Transactional(readOnly = true)
    public List<AdminCategoryDto> list() {
        return categories.findAll(Sort.by("sortOrder")).stream().map(this::toDto).toList();
    }

    @Transactional
    public AdminCategoryDto updateServiceCharge(String id, int serviceCharge) {
        if (serviceCharge < 0 || serviceCharge > 50000) {
            throw ApiException.badRequest("Service charge must be between 0 and 50000");
        }
        Category category = categories.findById(id).orElseThrow(() -> ApiException.notFound("Category not found"));
        category.updateServiceCharge(serviceCharge);
        categories.flush();
        rates.refreshCategoryOffers(id);
        return toDto(category);
    }

    @Transactional
    public AdminCategoryDto create(String name, String description, List<String> subcategories) {
        if (name == null || name.isBlank() || name.trim().length() > 120) {
            throw ApiException.badRequest("Category name is required and must be at most 120 characters");
        }
        String id = name.trim().toLowerCase(Locale.ROOT)
                .replaceAll("[^a-z0-9]+", "-")
                .replaceAll("(^-+|-+$)", "");
        if (id.isBlank()) {
            throw ApiException.badRequest("Category name must contain letters or numbers");
        }
        if (id.length() > 64) {
            id = id.substring(0, 64).replaceAll("-+$", "");
        }
        if (categories.existsById(id)) {
            throw ApiException.badRequest("A category with this name already exists");
        }
        if (description != null && description.length() > 500) {
            throw ApiException.badRequest("Category description must be at most 500 characters");
        }
        List<String> cleanSubcategories = subcategories == null ? List.of() : subcategories.stream()
                .map(String::trim)
                .filter(value -> !value.isBlank())
                .distinct()
                .toList();
        if (cleanSubcategories.size() > 50 || cleanSubcategories.stream().anyMatch(value -> value.length() > 120)) {
            throw ApiException.badRequest("Category supports up to 50 subcategories of at most 120 characters");
        }
        int nextOrder = categories.findAll().stream()
                .mapToInt(Category::getSortOrder)
                .max()
                .orElse(0) + 1;
        Category category = categories.save(new Category(id, name.trim(), nextOrder,
                description == null ? "" : description.trim(), cleanSubcategories));
        return toDto(category);
    }

    @Transactional
    public AdminCategoryDto updateActive(String id, boolean active) {
        Category category = categories.findById(id)
                .orElseThrow(() -> ApiException.notFound("Category not found"));
        category.updateActive(active);
        categories.flush();
        return toDto(category);
    }

    private AdminCategoryDto toDto(Category c) {
        long partners = sahayaks.count((root, q, cb) -> cb.equal(root.get("categoryId"), c.getId()));
        return new AdminCategoryDto(c.getId(), c.getName(), c.isActive(), c.getServiceCharge(), partners,
                c.getSortOrder(), c.getDescription(), c.getSubcategoryList());
    }
}
