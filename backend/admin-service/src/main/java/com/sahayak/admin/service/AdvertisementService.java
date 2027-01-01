package com.sahayak.admin.service;

import com.fasterxml.jackson.core.type.TypeReference;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.sahayak.admin.domain.AdminActivity;
import com.sahayak.admin.domain.Advertisement;
import com.sahayak.admin.domain.Advertisement.AdvertisementData;
import com.sahayak.admin.domain.AdvertisementRepository;
import com.sahayak.admin.repository.AdminActivityRepository;
import com.sahayak.admin.security.AdminJwtService.AdminPrincipal;
import com.sahayak.admin.web.dto.AdvertisementDtos.AdvertisementDto;
import com.sahayak.admin.web.dto.AdvertisementDtos.AdvertisementRequest;
import com.sahayak.common.error.ApiException;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.io.IOException;
import java.net.URI;
import java.time.Instant;
import java.util.ArrayList;
import java.util.Collections;
import java.util.List;
import java.util.UUID;

@Service
public class AdvertisementService {
    private static final TypeReference<List<String>> POSITIONS_TYPE = new TypeReference<>() {
    };
    private final AdvertisementRepository advertisements;
    private final AdminActivityRepository activity;
    private final ObjectMapper objectMapper;

    public AdvertisementService(AdvertisementRepository advertisements,
                                AdminActivityRepository activity, ObjectMapper objectMapper) {
        this.advertisements = advertisements;
        this.activity = activity;
        this.objectMapper = objectMapper;
    }

    @Transactional(readOnly = true)
    public List<AdvertisementDto> listAdmin() {
        return advertisements.findAllByOrderByPriorityDescDisplayOrderAscCreatedAtAsc()
                .stream().map(this::dto).toList();
    }

    @Transactional(readOnly = true)
    public List<AdvertisementDto> activeAt(String position, Instant now) {
        if (!validPosition(position)) throw ApiException.badRequest("Advertisement position is invalid");
        List<AdvertisementDto> active = advertisements.findAllByOrderByPriorityDescDisplayOrderAscCreatedAtAsc()
                .stream()
                .filter(ad -> ad.isEnabled()
                        && (ad.getStartsAt() == null || !now.isBefore(ad.getStartsAt()))
                        && (ad.getEndsAt() == null || now.isBefore(ad.getEndsAt())))
                .filter(ad -> readPositions(ad.getPositions()).contains(position)
                        || readPositions(ad.getPositions()).contains("GLOBAL"))
                .map(this::dto)
                .toList();
        return shuffleExactTies(active);
    }

    @Transactional
    public AdvertisementDto create(AdvertisementRequest request, AdminPrincipal admin) {
        AdvertisementData data = toData(request);
        Advertisement ad = new Advertisement(UUID.randomUUID(), admin.id(), Instant.now());
        ad.update(data, admin.id(), Instant.now());
        advertisements.save(ad);
        log(admin, "ADVERTISEMENT_CREATED", ad.getId(), "Advertisement created");
        return dto(ad);
    }

    @Transactional
    public AdvertisementDto update(UUID id, AdvertisementRequest request, AdminPrincipal admin) {
        Advertisement ad = find(id);
        ad.update(toData(request), admin.id(), Instant.now());
        log(admin, "ADVERTISEMENT_UPDATED", id, "Advertisement updated");
        return dto(ad);
    }

    @Transactional
    public void delete(UUID id, AdminPrincipal admin) {
        Advertisement ad = find(id);
        advertisements.delete(ad);
        log(admin, "ADVERTISEMENT_DELETED", id, "Advertisement deleted");
    }

    @Transactional
    public AdvertisementDto setEnabled(UUID id, boolean enabled, AdminPrincipal admin) {
        Advertisement ad = find(id);
        AdvertisementData current = new AdvertisementData(ad.getTitle(), ad.getSubtitle(), ad.getImageUrl(),
                ad.getButtonText(), ad.getTargetType(), ad.getTargetUrl(), ad.getPositions(),
                ad.getPriority(), ad.getDisplayOrder(), enabled, ad.getStartsAt(), ad.getEndsAt(),
                ad.getImageWidth(), ad.getImageHeight(), ad.getBackgroundColor(), ad.getObjectFit());
        ad.update(current, admin.id(), Instant.now());
        log(admin, enabled ? "ADVERTISEMENT_ENABLED" : "ADVERTISEMENT_DISABLED", id,
                enabled ? "Advertisement enabled" : "Advertisement disabled");
        return dto(ad);
    }

    @Transactional
    public void trackImpression(UUID id, Instant now) {
        if (advertisements.recordImpression(id, now) == 0) {
            throw ApiException.notFound("Active advertisement not found");
        }
    }

    @Transactional
    public void trackClick(UUID id, Instant now) {
        if (advertisements.recordClick(id, now) == 0) {
            throw ApiException.notFound("Active advertisement not found");
        }
    }

    private AdvertisementData toData(AdvertisementRequest request) {
        List<String> positions = request.positions().stream().distinct().toList();
        if (positions.size() != request.positions().size()
                || positions.stream().anyMatch(position -> !validPosition(position))) {
            throw ApiException.badRequest("Select valid, non-duplicate advertisement positions");
        }
        String targetType = request.targetType();
        String targetUrl = clean(request.targetUrl());
        validateTarget(targetType, targetUrl);
        if (request.endsAt() != null && request.startsAt() != null
                && !request.endsAt().isAfter(request.startsAt())) {
            throw ApiException.badRequest("Advertisement end time must be after start time");
        }
        return new AdvertisementData(cleanRequired(request.title()), clean(request.subtitle()),
                validateImageUrl(request.imageUrl()), clean(request.buttonText()), targetType, targetUrl,
                writePositions(positions), request.priority(), request.displayOrder(), request.enabled(),
                request.startsAt(), request.endsAt(), request.imageWidth(), request.imageHeight(),
                clean(request.backgroundColor()), clean(request.objectFit()));
    }

    private AdvertisementDto dto(Advertisement ad) {
        return new AdvertisementDto(ad.getId(), ad.getTitle(), ad.getSubtitle(), ad.getImageUrl(),
                ad.getButtonText(), ad.getTargetType(), ad.getTargetUrl(), readPositions(ad.getPositions()),
                ad.getPriority(), ad.getDisplayOrder(), ad.isEnabled(), ad.getStartsAt(), ad.getEndsAt(),
                ad.getImageWidth(), ad.getImageHeight(), ad.getBackgroundColor(), ad.getObjectFit(),
                ad.getImpressions(), ad.getClicks(), ad.getVersion(), ad.getCreatedAt(), ad.getUpdatedAt());
    }

    private String writePositions(List<String> positions) {
        try {
            return objectMapper.writeValueAsString(positions);
        } catch (IOException ex) {
            throw ApiException.badRequest("Advertisement positions are invalid");
        }
    }

    private List<String> readPositions(String value) {
        try {
            return objectMapper.readValue(value, POSITIONS_TYPE);
        } catch (IOException ex) {
            throw new IllegalStateException("Stored advertisement positions are invalid", ex);
        }
    }

    private List<AdvertisementDto> shuffleExactTies(List<AdvertisementDto> ordered) {
        List<AdvertisementDto> result = new ArrayList<>();
        for (int start = 0; start < ordered.size();) {
            AdvertisementDto first = ordered.get(start);
            int end = start + 1;
            while (end < ordered.size()
                    && ordered.get(end).priority() == first.priority()
                    && ordered.get(end).displayOrder() == first.displayOrder()) {
                end++;
            }
            List<AdvertisementDto> ties = new ArrayList<>(ordered.subList(start, end));
            Collections.shuffle(ties);
            result.addAll(ties);
            start = end;
        }
        return result;
    }

    private Advertisement find(UUID id) {
        return advertisements.findById(id).orElseThrow(() -> ApiException.notFound("Advertisement not found"));
    }

    private static boolean validPosition(String position) {
        return List.of("CUSTOMER_HOME", "SAHAYAK_HOME", "SEARCH_RESULTS",
                "BOOKING_DETAILS", "EARNINGS", "GLOBAL").contains(position);
    }

    private String validateImageUrl(String raw) {
        String value = clean(raw);
        if (value == null) return null;
        String assetPrefix = "/api/v1/home-banners/assets/";
        if (value.startsWith(assetPrefix)) {
            try {
                return assetPrefix + UUID.fromString(value.substring(assetPrefix.length()));
            } catch (IllegalArgumentException ex) {
                throw ApiException.badRequest("Advertisement image asset path is invalid");
            }
        }
        URI uri = parseUri(value, "Advertisement image URL must use HTTPS");
        if (!"https".equalsIgnoreCase(uri.getScheme()) || uri.getHost() == null
                || uri.getUserInfo() != null) {
            throw ApiException.badRequest("Advertisement image URL must use HTTPS");
        }
        return value;
    }

    private void validateTarget(String type, String target) {
        if (List.of("NONE", "SUBSCRIPTION", "LIVE_WORK", "PROFILE").contains(type)) {
            if (target != null) throw ApiException.badRequest("This advertisement action does not need a target URL");
            return;
        }
        if (target == null) throw ApiException.badRequest("Choose a target URL for this advertisement");
        if ("EXTERNAL_URL".equals(type)) {
            URI uri = parseUri(target, "Advertisement links must be valid HTTPS URLs");
            if (!"https".equalsIgnoreCase(uri.getScheme()) || uri.getHost() == null
                    || uri.getUserInfo() != null) {
                throw ApiException.badRequest("Advertisement links must use HTTPS");
            }
        } else if ("CUSTOM_LINK".equals(type) || "OFFER".equals(type)) {
            if (!target.startsWith("/") || target.startsWith("//")
                    || target.contains("\\") || target.contains("..")) {
                throw ApiException.badRequest("Advertisement app links must be safe app routes");
            }
        } else if (!target.matches("[A-Za-z0-9._:-]{1,128}")) {
            throw ApiException.badRequest("Advertisement target identifier is invalid");
        }
    }

    private static URI parseUri(String value, String message) {
        try {
            return URI.create(value);
        } catch (IllegalArgumentException ex) {
            throw ApiException.badRequest(message);
        }
    }

    private void log(AdminPrincipal admin, String actionName, UUID id, String details) {
        activity.save(new AdminActivity(admin.id(), admin.email(), actionName,
                "ADVERTISEMENT", id.toString(), details));
    }

    private static String cleanRequired(String value) {
        String result = clean(value);
        if (result == null) throw ApiException.badRequest("Advertisement title is required");
        return result;
    }

    private static String clean(String value) {
        if (value == null) return null;
        String result = value.replaceAll("[\\p{Cntrl}&&[^\\r\\n\\t]]", "").trim();
        return result.isEmpty() ? null : result;
    }
}
