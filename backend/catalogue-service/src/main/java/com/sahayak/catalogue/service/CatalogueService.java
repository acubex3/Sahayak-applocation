package com.sahayak.catalogue.service;

import com.sahayak.catalogue.domain.Availability;
import com.sahayak.catalogue.domain.Category;
import com.sahayak.catalogue.domain.ListingStatus;
import com.sahayak.catalogue.domain.Sahayak;
import com.sahayak.catalogue.domain.SahayakReview;
import com.sahayak.catalogue.repository.CategoryRepository;
import com.sahayak.catalogue.repository.SahayakRepository;
import com.sahayak.catalogue.repository.SahayakReviewRepository;
import com.sahayak.catalogue.web.dto.CatalogueDtos.CategoryDto;
import com.sahayak.catalogue.web.dto.CatalogueDtos.ListingStatusDto;
import com.sahayak.catalogue.web.dto.CatalogueDtos.PartnerListingRequest;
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

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.time.Instant;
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
    private final SahayakReviewRepository reviewRepository;

    public CatalogueService(CategoryRepository categoryRepository, SahayakRepository sahayakRepository,
                            SahayakReviewRepository reviewRepository) {
        this.categoryRepository = categoryRepository;
        this.sahayakRepository = sahayakRepository;
        this.reviewRepository = reviewRepository;
    }

    /** Called by booking-service. One review per booking; repeating the call updates it and the aggregate. */
    @Transactional
    public void recordReview(String sahayakId, ReviewRequest request) {
        if (request.bookingId() == null || request.bookingId().isBlank()) {
            throw ApiException.badRequest("Booking id is required");
        }
        if (request.rating() < 1 || request.rating() > 5) {
            throw ApiException.badRequest("Rating must be between 1 and 5");
        }
        Sahayak sahayak = sahayakRepository.findForRateUpdate(sahayakId)
                .orElseThrow(() -> ApiException.notFound("Sahayak not found"));
        String reviewer = request.reviewerName() == null || request.reviewerName().isBlank()
                ? "Customer" : request.reviewerName().trim();
        String comment = request.comment() == null ? "" : request.comment().trim();
        BigDecimal rating = BigDecimal.valueOf(request.rating());
        SahayakReview existing = reviewRepository.findByBookingId(request.bookingId()).orElse(null);
        if (existing == null) {
            reviewRepository.save(new SahayakReview(sahayak, request.bookingId(), reviewer, rating,
                    comment, Instant.now()));
        } else {
            existing.update(reviewer, rating, comment);
        }
        reviewRepository.flush();
        BigDecimal average = reviewRepository.averageRating(sahayakId);
        sahayak.applyRating(average == null ? BigDecimal.ZERO : average.setScale(1, RoundingMode.HALF_UP),
                (int) reviewRepository.countBySahayakId(sahayakId));
    }

    public record ReviewRequest(String bookingId, String reviewerName, int rating, String comment) {
    }

    @Transactional(readOnly = true)
    public List<CategoryDto> categories() {
        return categoryRepository.findByActiveTrueOrderBySortOrderAsc().stream()
                .map(CategoryDto::from)
                .toList();
    }

    @Transactional(readOnly = true)
    public List<SahayakSummaryDto> listSahayaks(String categoryId, String query, Availability availability,
                                                Double viewerLat, Double viewerLng) {
        if (categoryId != null && !categoryId.isBlank()
                && categoryRepository.findById(categoryId).filter(Category::isActive).isEmpty()) {
            return List.of();
        }
        return sahayakRepository.findAll(filter(categoryId, query, availability), LISTING_ORDER).stream()
                .map(s -> SahayakSummaryDto.from(s, viewerLat, viewerLng))
                .toList();
    }

    @Transactional(readOnly = true)
    public SahayakDetailDto sahayakDetails(String id, Double viewerLat, Double viewerLng) {
        Sahayak sahayak = sahayakRepository.findById(id)
                .filter(Sahayak::isListed)
                .filter(s -> categoryRepository.findById(s.getCategoryId())
                        .filter(Category::isActive)
                        .isPresent())
                .orElseThrow(() -> ApiException.notFound("Sahayak not found"));
        return SahayakDetailDto.from(sahayak, viewerLat, viewerLng);
    }

    /** Called by admin-service on approval. Creates or refreshes a listing that stays hidden until accepted. */
    @Transactional
    public ListingStatusDto publishPartnerListing(PartnerListingRequest request) {
        if (request.id() == null || request.id().isBlank()) {
            throw ApiException.badRequest("Partner id is required");
        }
        if (request.name() == null || request.name().isBlank()) {
            throw ApiException.badRequest("Partner name is required");
        }
        Category category = categoryRepository.findById(request.categoryId())
                .filter(Category::isActive)
                .orElseThrow(() -> ApiException.badRequest("Unknown category"));
        Sahayak sahayak = sahayakRepository.findById(request.id()).orElse(null);
        if (sahayak == null) {
            sahayak = new Sahayak(request.id(), request.name().trim(), category.getId(),
                    category.getDefaultVisitFee(), request.latitude(), request.longitude());
            sahayakRepository.save(sahayak);
        } else {
            sahayak.applyPartnerDetails(request.name().trim(), category.getId(),
                    category.getDefaultVisitFee(), request.latitude(), request.longitude());
        }
        return new ListingStatusDto(sahayak.getListingStatus().name());
    }

    @Transactional(readOnly = true)
    public ListingStatusDto listingStatus(String sahayakId) {
        return sahayakRepository.findById(sahayakId)
                .map(s -> new ListingStatusDto(s.getListingStatus().name()))
                .orElse(new ListingStatusDto("NONE"));
    }

    @Transactional
    public void heartbeat(String sahayakId) {
        Sahayak sahayak = sahayakRepository.findById(sahayakId)
                .orElseThrow(() -> ApiException.notFound("Listing not found"));
        sahayak.heartbeat(Instant.now());
    }

    @Transactional
    public ListingStatusDto acceptListing(String sahayakId) {
        Sahayak sahayak = sahayakRepository.findById(sahayakId)
                .orElseThrow(() -> ApiException.notFound("Listing not found"));
        sahayak.accept();
        return new ListingStatusDto(sahayak.getListingStatus().name());
    }

    @Transactional
    public void deletePartnerListing(String sahayakId) {
        sahayakRepository.findById(sahayakId).ifPresent(Sahayak::markDeleted);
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
            predicates.add(listedPredicate(root, cb));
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
        return (root, criteria, cb) -> cb.and(listedPredicate(root, cb), textPredicate(root, cb, needle));
    }

    private static Predicate listedPredicate(Root<Sahayak> root, CriteriaBuilder cb) {
        return cb.equal(root.get("listingStatus"), ListingStatus.ACTIVE);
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
