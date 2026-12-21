package com.sahayak.admin.service;

import com.fasterxml.jackson.core.type.TypeReference;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.sahayak.admin.domain.AdminActivity;
import com.sahayak.admin.domain.HomeBanner;
import com.sahayak.admin.domain.HomeBanner.HomeBannerData;
import com.sahayak.admin.domain.HomeBannerRepository;
import com.sahayak.admin.repository.AdminActivityRepository;
import com.sahayak.admin.security.AdminJwtService.AdminPrincipal;
import com.sahayak.admin.web.dto.HomeBannerDtos.BannerDto;
import com.sahayak.admin.web.dto.HomeBannerDtos.BannerRequest;
import com.sahayak.common.error.ApiException;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.io.IOException;
import java.net.URI;
import java.time.Instant;
import java.util.ArrayList;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.UUID;

@Service
public class HomeBannerService {
    private static final int MAX_BANNERS = 10;
    private static final int MAX_CONFIG_JSON_LENGTH = 16_384;
    private static final TypeReference<Map<String, Object>> MAP_TYPE = new TypeReference<>() {
    };

    private final HomeBannerRepository banners;
    private final AdminActivityRepository activity;
    private final ObjectMapper objectMapper;

    public HomeBannerService(HomeBannerRepository banners, AdminActivityRepository activity,
                             ObjectMapper objectMapper) {
        this.banners = banners;
        this.activity = activity;
        this.objectMapper = objectMapper;
    }

    @Transactional(readOnly = true)
    public List<BannerDto> listAdmin() {
        return banners.findAllByOrderByOrderIndexAscCreatedAtAsc().stream().map(this::dto).toList();
    }

    @Transactional(readOnly = true)
    public List<BannerDto> listPublic(boolean newUser, String city, String area, Instant now) {
        return banners.findAllByStatusOrderByOrderIndexAscCreatedAtAsc("PUBLISHED").stream()
                .filter(b -> (b.getStartsAt() == null || !now.isBefore(b.getStartsAt()))
                        && (b.getEndsAt() == null || now.isBefore(b.getEndsAt())))
                .filter(b -> switch (b.getAudience()) {
                    case "NEW_USERS" -> newUser;
                    case "CITY" -> same(b.getTargetCity(), city);
                    case "AREA" -> same(b.getTargetCity(), city) && same(b.getTargetArea(), area);
                    default -> true;
                })
                .map(this::dto)
                .toList();
    }

    @Transactional
    public BannerDto create(BannerRequest request, AdminPrincipal admin) {
        HomeBannerData data = toData(request);
        if (banners.count() >= MAX_BANNERS) {
            throw ApiException.badRequest("A maximum of 10 Home Banners can be configured");
        }
        HomeBanner banner = new HomeBanner(UUID.randomUUID(), admin.id(), Instant.now());
        banner.update(data, admin.id(), Instant.now());
        banners.save(banner);
        log(admin, "HOME_BANNER_CREATED", banner.getId(), "Home Banner created");
        return dto(banner);
    }

    @Transactional
    public BannerDto update(UUID id, BannerRequest request, AdminPrincipal admin) {
        HomeBanner banner = find(id);
        Instant now = Instant.now();
        banner.update(toData(request), admin.id(), now);
        banner.saveAsDraft(admin.id(), now);
        log(admin, "HOME_BANNER_UPDATED", id, "Home Banner updated");
        return dto(banner);
    }

    @Transactional
    public BannerDto publish(UUID id, boolean enabled, AdminPrincipal admin) {
        HomeBanner banner = find(id);
        if (enabled) {
            banner.publish(admin.id(), Instant.now());
        } else {
            banner.disable(admin.id(), Instant.now());
        }
        log(admin, enabled ? "HOME_BANNER_PUBLISHED" : "HOME_BANNER_DISABLED",
                id, enabled ? "Home Banner published" : "Home Banner disabled");
        return dto(banner);
    }

    @Transactional
    public void delete(UUID id, AdminPrincipal admin) {
        HomeBanner banner = find(id);
        banners.delete(banner);
        log(admin, "HOME_BANNER_DELETED", id, "Home Banner deleted");
    }

    @Transactional
    public List<BannerDto> reorder(List<UUID> ids, AdminPrincipal admin) {
        List<HomeBanner> current = banners.findAllByOrderByOrderIndexAscCreatedAtAsc();
        if (ids.size() != current.size() || new HashSet<>(ids).size() != ids.size()
                || !new HashSet<>(ids).equals(current.stream().map(HomeBanner::getId)
                .collect(java.util.stream.Collectors.toSet()))) {
            throw ApiException.badRequest("Reorder must include every Home Banner exactly once");
        }
        Map<UUID, HomeBanner> byId = current.stream().collect(
                java.util.stream.Collectors.toMap(HomeBanner::getId, b -> b));
        Instant now = Instant.now();
        List<HomeBanner> reordered = new ArrayList<>();
        for (int i = 0; i < ids.size(); i++) {
            HomeBanner banner = byId.get(ids.get(i));
            banner.setOrderIndex(i, admin.id(), now);
            reordered.add(banner);
        }
        banners.saveAll(reordered);
        log(admin, "HOME_BANNERS_REORDERED", "all", "Home Banner slide order updated");
        return reordered.stream().map(this::dto).toList();
    }

    @Transactional
    public void reset(AdminPrincipal admin) {
        banners.deleteAllInBatch();
        log(admin, "HOME_BANNERS_RESET", "all", "Home Banners reset to the built-in default");
    }

    private HomeBanner find(UUID id) {
        return banners.findById(id).orElseThrow(() -> ApiException.notFound("Home Banner not found"));
    }

    private HomeBannerData toData(BannerRequest request) {
        String action = request.tapAction();
        String target = clean(request.targetUrl());
        validateTarget(action, target);
        if (request.endsAt() != null && request.startsAt() != null
                && !request.endsAt().isAfter(request.startsAt())) {
            throw ApiException.badRequest("End time must be after start time");
        }
        String audience = request.audience();
        if (("CITY".equals(audience) || "AREA".equals(audience)) && blank(request.targetCity())) {
            throw ApiException.badRequest("City targeting requires a city");
        }
        if ("AREA".equals(audience) && blank(request.targetArea())) {
            throw ApiException.badRequest("Area targeting requires an area");
        }
        return new HomeBannerData(
                clean(request.tagText()), clean(request.headlineLine1()), clean(request.headlineLine2()),
                clean(request.subtitle()), clean(request.buttonText()),
                validateImageUrl(request.backgroundImageUrl()), validateImageUrl(request.foregroundImageUrl()),
                json(request.styleConfig()), json(request.animationConfig()), action, target, audience,
                clean(request.targetCity()), clean(request.targetArea()), request.startsAt(), request.endsAt(),
                request.orderIndex());
    }

    private String json(Map<String, Object> value) {
        try {
            String json = objectMapper.writeValueAsString(value);
            if (json.length() > MAX_CONFIG_JSON_LENGTH) {
                throw ApiException.badRequest("Banner style and animation settings are too large");
            }
            return json;
        } catch (IOException ex) {
            throw ApiException.badRequest("Banner style or animation settings are invalid");
        }
    }

    private BannerDto dto(HomeBanner banner) {
        return new BannerDto(banner.getId(), banner.getTagText(), banner.getHeadlineLine1(),
                banner.getHeadlineLine2(), banner.getSubtitle(), banner.getButtonText(),
                banner.getBackgroundImageUrl(), banner.getForegroundImageUrl(),
                readJson(banner.getStyleConfig()), readJson(banner.getAnimationConfig()),
                banner.getTapAction(), banner.getTargetUrl(), banner.getAudience(), banner.getTargetCity(),
                banner.getTargetArea(), banner.getStartsAt(), banner.getEndsAt(), banner.getStatus(),
                banner.getOrderIndex(), banner.getVersion(), banner.getCreatedAt(), banner.getUpdatedAt());
    }

    private Map<String, Object> readJson(String value) {
        try {
            return objectMapper.readValue(value, MAP_TYPE);
        } catch (IOException ex) {
            throw new IllegalStateException("Stored Home Banner configuration is invalid", ex);
        }
    }

    private String validateImageUrl(String raw) {
        String url = clean(raw);
        if (url == null) return null;
        String assetPrefix = "/api/v1/home-banners/assets/";
        if (url.startsWith(assetPrefix)) {
            try {
                return assetPrefix + UUID.fromString(url.substring(assetPrefix.length()));
            } catch (IllegalArgumentException ex) {
                throw ApiException.badRequest("Banner image asset path is invalid");
            }
        }
        try {
            URI uri = URI.create(url);
            if (!"https".equalsIgnoreCase(uri.getScheme()) || uri.getHost() == null
                    || uri.getUserInfo() != null) {
                throw ApiException.badRequest("Banner images must use HTTPS or the Home Banner upload service");
            }
        } catch (IllegalArgumentException ex) {
            throw ApiException.badRequest("Banner image URL is invalid");
        }
        return url;
    }

    private void validateTarget(String action, String target) {
        if ("NONE".equals(action) || "LIVE_WORK".equals(action)) {
            if (target != null) throw ApiException.badRequest("This banner action does not use a target URL");
            return;
        }
        if (target == null) throw ApiException.badRequest("Choose a target for this banner action");
        if ("EXTERNAL_URL".equals(action)) {
            URI uri;
            try {
                uri = URI.create(target);
            } catch (IllegalArgumentException ex) {
                throw ApiException.badRequest("Banner links must be valid HTTPS URLs");
            }
            if (!"https".equalsIgnoreCase(uri.getScheme()) || uri.getHost() == null
                    || uri.getUserInfo() != null) {
                throw ApiException.badRequest("Banner links must use HTTPS");
            }
        } else if ("SCREEN_ROUTE".equals(action)) {
            if (!target.startsWith("/") || target.startsWith("//")
                    || target.contains("\\") || target.contains("..")) {
                throw ApiException.badRequest("Banner screen routes must be safe app routes");
            }
        } else if (!target.matches("[A-Za-z0-9._:-]{1,128}")) {
            throw ApiException.badRequest("Banner target identifier is invalid");
        }
    }

    private void log(AdminPrincipal admin, String actionName, Object id, String details) {
        activity.save(new AdminActivity(admin.id(), admin.email(), actionName,
                "HOME_BANNER", id.toString(), details));
    }

    private static String clean(String value) {
        if (value == null) return null;
        String result = value.replaceAll("[\\p{Cntrl}&&[^\\r\\n\\t]]", "").trim();
        return result.isEmpty() ? null : result;
    }

    private static boolean blank(String value) {
        return value == null || value.isBlank();
    }

    private static boolean same(String expected, String supplied) {
        return expected != null && supplied != null && expected.equalsIgnoreCase(supplied.trim());
    }
}
