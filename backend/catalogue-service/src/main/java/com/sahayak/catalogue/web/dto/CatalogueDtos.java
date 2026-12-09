package com.sahayak.catalogue.web.dto;

import com.sahayak.catalogue.domain.Availability;
import com.sahayak.catalogue.domain.Category;
import com.sahayak.catalogue.domain.Sahayak;
import com.sahayak.catalogue.domain.SahayakRate;
import com.sahayak.catalogue.domain.SahayakReview;

import java.math.BigDecimal;
import java.time.Instant;
import java.util.List;

public final class CatalogueDtos {

    private CatalogueDtos() {
    }

    public record PartnerListingRequest(String id, String name, String categoryId, Double latitude, Double longitude) {
    }

    public record ListingStatusDto(String status) {
    }

    public record CategoryDto(String id, String name) {
        public static CategoryDto from(Category category) {
            return new CategoryDto(category.getId(), category.getName());
        }
    }

    public record SahayakSummaryDto(
            String id,
            String name,
            String title,
            String shortTitle,
            String categoryId,
            int experienceYears,
            BigDecimal rating,
            int reviewCount,
            BigDecimal distanceKm,
            int visitFee,
            Availability availability,
            String busyUntil,
            boolean verified,
            int jobsDone,
            int etaMinutes,
            String photoPath) {

        public static SahayakSummaryDto from(Sahayak s) {
            return new SahayakSummaryDto(s.getId(), s.getName(), s.getTitle(), s.getShortTitle(),
                    s.getCategoryId(), s.getExperienceYears(), s.getRating(), s.getReviewCount(),
                    s.getDistanceKm(), s.getVisitFee(), s.getAvailability(), s.getBusyUntil(),
                    s.isVerified(), s.getJobsDone(), s.getEtaMinutes(), s.getPhotoPath());
        }
    }

    public record SahayakDetailDto(
            SahayakSummaryDto summary,
            String about,
            Double lat,
            Double lng,
            List<String> skills,
            List<RateDto> rates,
            List<ReviewDto> reviews) {

        public static SahayakDetailDto from(Sahayak s) {
            return new SahayakDetailDto(
                    SahayakSummaryDto.from(s),
                    s.getAbout(),
                    s.getLat(),
                    s.getLng(),
                    List.copyOf(s.getSkills()),
                    s.getRates().stream().filter(SahayakRate::isPartnerApproved).map(RateDto::from).toList(),
                    s.getReviews().stream().map(ReviewDto::from).toList());
        }
    }

    public record RateDto(String title, String subtitle, int price) {
        public static RateDto from(SahayakRate rate) {
            return new RateDto(rate.getTitle(), rate.getSubtitle(), rate.getPrice());
        }
    }

    public record ReviewDto(String reviewerName, BigDecimal rating, String comment, Instant createdAt) {
        public static ReviewDto from(SahayakReview review) {
            return new ReviewDto(review.getReviewerName(), review.getRating(), review.getComment(),
                    review.getCreatedAt());
        }
    }
}
