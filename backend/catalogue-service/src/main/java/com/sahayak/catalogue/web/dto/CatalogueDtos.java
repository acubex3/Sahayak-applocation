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
            String photoPath,
            boolean online,
            Instant lastSeenAt) {

        public static SahayakSummaryDto from(Sahayak s) {
            return from(s, null, null);
        }

        /** Distance and arrival time are derived from the viewer's coordinates when both sides have them. */
        public static SahayakSummaryDto from(Sahayak s, Double viewerLat, Double viewerLng) {
            BigDecimal distance = s.getDistanceKm();
            int eta = s.getEtaMinutes();
            if (isCoordinate(viewerLat, viewerLng) && isCoordinate(s.getLat(), s.getLng())) {
                double km = haversineKm(viewerLat, viewerLng, s.getLat(), s.getLng());
                distance = BigDecimal.valueOf(Math.max(km, 0.1)).setScale(1, java.math.RoundingMode.HALF_UP);
                eta = (int) Math.min(180, Math.round(10 + km * 3));
            }
            return new SahayakSummaryDto(s.getId(), s.getName(), s.getTitle(), s.getShortTitle(),
                    s.getCategoryId(), s.getExperienceYears(), s.getRating(), s.getReviewCount(),
                    distance, s.getVisitFee(), s.getAvailability(), s.getBusyUntil(),
                    s.isVerified(), s.getJobsDone(), eta, s.getPhotoPath(),
                    s.getLastSeenAt() != null && s.getLastSeenAt().isAfter(Instant.now().minus(java.time.Duration.ofDays(3))),
                    s.getLastSeenAt());
        }

        private static boolean isCoordinate(Double lat, Double lng) {
            return lat != null && lng != null && Math.abs(lat) <= 90 && Math.abs(lng) <= 180
                    && !(lat == 0 && lng == 0);
        }

        private static double haversineKm(double lat1, double lng1, double lat2, double lng2) {
            double dLat = Math.toRadians(lat2 - lat1);
            double dLng = Math.toRadians(lng2 - lng1);
            double a = Math.sin(dLat / 2) * Math.sin(dLat / 2)
                    + Math.cos(Math.toRadians(lat1)) * Math.cos(Math.toRadians(lat2))
                    * Math.sin(dLng / 2) * Math.sin(dLng / 2);
            return 6371.0 * 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a));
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
            return from(s, null, null);
        }

        public static SahayakDetailDto from(Sahayak s, Double viewerLat, Double viewerLng) {
            return new SahayakDetailDto(
                    SahayakSummaryDto.from(s, viewerLat, viewerLng),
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
