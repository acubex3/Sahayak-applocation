package com.sahayak.catalogue.service;

import com.sahayak.catalogue.domain.Availability;
import com.sahayak.catalogue.domain.Sahayak;
import com.sahayak.catalogue.repository.CategoryRepository;
import com.sahayak.catalogue.repository.SahayakRepository;
import com.sahayak.catalogue.web.dto.CatalogueDtos.CategoryDto;
import com.sahayak.catalogue.web.dto.CatalogueDtos.SahayakDetailDto;
import com.sahayak.catalogue.web.dto.CatalogueDtos.SahayakSummaryDto;
import com.sahayak.common.error.ApiException;
import jakarta.persistence.criteria.CriteriaBuilder;
import jakarta.persistence.criteria.Predicate;
import jakarta.persistence.criteria.Root;
import org.springframework.data.domain.Sort;
import org.springframework.data.jpa.domain.Specification;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.ArrayList;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Locale;

@Service
public class CatalogueService {

    private static final int MAX_SUGGESTIONS = 8;
    private static final Sort LISTING_ORDER = Sort.by(Sort.Order.desc("rating"), Sort.Order.asc("name"));

    private final CategoryRepository categoryRepository;
    private final SahayakRepository sahayakRepository;

    public CatalogueService(CategoryRepository categoryRepository, SahayakRepository sahayakRepository) {
        this.categoryRepository = categoryRepository;
        this.sahayakRepository = sahayakRepository;
    }

    @Transactional(readOnly = true)
    public List<CategoryDto> categories() {
        return categoryRepository.findByActiveTrueOrderBySortOrderAsc().stream()
                .map(CategoryDto::from)
                .toList();
    }

    @Transactional(readOnly = true)
    public List<SahayakSummaryDto> listSahayaks(String categoryId, String query, Availability availability) {
        return sahayakRepository.findAll(filter(categoryId, query, availability), LISTING_ORDER).stream()
                .map(SahayakSummaryDto::from)
                .toList();
    }

    @Transactional(readOnly = true)
    public SahayakDetailDto sahayakDetails(String id) {
        Sahayak sahayak = sahayakRepository.findById(id)
                .orElseThrow(() -> ApiException.notFound("Sahayak not found"));
        return SahayakDetailDto.from(sahayak);
    }

    @Transactional(readOnly = true)
    public List<String> suggestions(String query) {
        String needle = normalise(query);
        if (needle == null) {
            return List.of();
        }
        LinkedHashSet<String> names = new LinkedHashSet<>();
        for (Sahayak sahayak : sahayakRepository.findAll(matchesText(needle), LISTING_ORDER)) {
            names.add(sahayak.getName());
            names.add(sahayak.getShortTitle());
            if (names.size() >= MAX_SUGGESTIONS) {
                break;
            }
        }
        return names.stream().limit(MAX_SUGGESTIONS).toList();
    }

    static Specification<Sahayak> filter(String categoryId, String query, Availability availability) {
        String needle = normalise(query);
        return (root, criteria, cb) -> {
            List<Predicate> predicates = new ArrayList<>();
            if (categoryId != null && !categoryId.isBlank()) {
                predicates.add(cb.equal(root.get("categoryId"), categoryId));
            }
            if (availability != null) {
                predicates.add(cb.equal(root.get("availability"), availability));
            }
            if (needle != null) {
                predicates.add(textPredicate(root, cb, needle));
            }
            return cb.and(predicates.toArray(new Predicate[0]));
        };
    }

    private static Specification<Sahayak> matchesText(String needle) {
        return (root, criteria, cb) -> textPredicate(root, cb, needle);
    }

    private static Predicate textPredicate(Root<Sahayak> root, CriteriaBuilder cb, String needle) {
        String pattern = "%" + needle + "%";
        return cb.or(
                cb.like(cb.lower(root.get("name")), pattern),
                cb.like(cb.lower(root.get("title")), pattern),
                cb.like(cb.lower(root.get("shortTitle")), pattern));
    }

    private static String normalise(String query) {
        if (query == null || query.isBlank()) {
            return null;
        }
        return query.trim().toLowerCase(Locale.ROOT);
    }
}
