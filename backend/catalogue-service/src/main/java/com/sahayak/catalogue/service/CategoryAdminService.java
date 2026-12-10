package com.sahayak.catalogue.service;

import com.sahayak.catalogue.domain.Category;
import com.sahayak.catalogue.repository.CategoryRepository;
import com.sahayak.catalogue.repository.SahayakRepository;
import com.sahayak.common.error.ApiException;
import org.springframework.data.domain.Sort;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;

/** Lets admins review categories and change the standard service charge offered to partners. */
@Service
public class CategoryAdminService {

    public record AdminCategoryDto(String id, String name, boolean active, int serviceCharge, long partners) {}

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

    private AdminCategoryDto toDto(Category c) {
        long partners = sahayaks.count((root, q, cb) -> cb.equal(root.get("categoryId"), c.getId()));
        return new AdminCategoryDto(c.getId(), c.getName(), c.isActive(), c.getServiceCharge(), partners);
    }
}
