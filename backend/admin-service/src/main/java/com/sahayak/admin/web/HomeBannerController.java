package com.sahayak.admin.web;

import com.sahayak.admin.domain.AdminWorkspace;
import com.sahayak.admin.security.AdminJwtService.AdminPrincipal;
import com.sahayak.admin.service.AdminAccess;
import com.sahayak.admin.service.HomeBannerAssetService;
import com.sahayak.admin.service.HomeBannerService;
import com.sahayak.admin.service.HomeBannerAssetService.CompressedImage;
import com.sahayak.admin.web.dto.HomeBannerDtos.AssetDto;
import com.sahayak.admin.web.dto.HomeBannerDtos.BannerDto;
import com.sahayak.admin.web.dto.HomeBannerDtos.BannerRequest;
import com.sahayak.admin.web.dto.HomeBannerDtos.ReorderRequest;
import com.sahayak.common.api.ApiResponse;
import com.sahayak.common.error.ApiException;
import jakarta.validation.Valid;
import org.springframework.http.CacheControl;
import org.springframework.http.HttpHeaders;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestHeader;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.multipart.MultipartFile;

import java.time.Duration;
import java.time.Instant;
import java.util.List;
import java.util.UUID;

@RestController
public class HomeBannerController {
    private final HomeBannerService banners;
    private final HomeBannerAssetService assets;
    private final AdminAccess access;
    private final JdbcTemplate jdbc;

    public HomeBannerController(HomeBannerService banners, HomeBannerAssetService assets,
                                AdminAccess access, JdbcTemplate jdbc) {
        this.banners = banners;
        this.assets = assets;
        this.access = access;
        this.jdbc = jdbc;
    }

    @GetMapping("/api/v1/home-banners")
    public ResponseEntity<ApiResponse<List<BannerDto>>> publicBanners(
            @RequestParam(defaultValue = "false") boolean newUser,
            @RequestParam(required = false) String city,
            @RequestParam(required = false) String area,
            @RequestHeader(value = HttpHeaders.IF_NONE_MATCH, required = false) String ifNoneMatch) {
        List<BannerDto> data = banners.listPublic(newUser, city, area, Instant.now());
        String etag = etag(data);
        if (etag.equals(ifNoneMatch)) {
            return ResponseEntity.status(HttpStatus.NOT_MODIFIED).eTag(etag).build();
        }
        return ResponseEntity.ok()
                .eTag(etag)
                .cacheControl(CacheControl.maxAge(Duration.ofMinutes(5)).cachePublic())
                .body(ApiResponse.ok(data));
    }

    @GetMapping("/api/v1/admin/home-banners")
    public ApiResponse<List<BannerDto>> adminBanners(@AuthenticationPrincipal AdminPrincipal principal) {
        access.require(principal, AdminWorkspace.SUPER_ADMIN);
        return ApiResponse.ok(banners.listAdmin());
    }

    @PostMapping("/api/v1/admin/home-banners")
    public ApiResponse<BannerDto> create(@AuthenticationPrincipal AdminPrincipal principal,
                                         @Valid @RequestBody BannerRequest request) {
        access.require(principal, AdminWorkspace.SUPER_ADMIN);
        return ApiResponse.ok(banners.create(request, principal), "Home Banner saved as draft");
    }

    @PutMapping("/api/v1/admin/home-banners/{id}")
    public ApiResponse<BannerDto> update(@AuthenticationPrincipal AdminPrincipal principal,
                                         @PathVariable UUID id,
                                         @Valid @RequestBody BannerRequest request) {
        access.require(principal, AdminWorkspace.SUPER_ADMIN);
        return ApiResponse.ok(banners.update(id, request, principal), "Home Banner updated");
    }

    @PostMapping("/api/v1/admin/home-banners/{id}/publish")
    public ApiResponse<BannerDto> publish(@AuthenticationPrincipal AdminPrincipal principal,
                                          @PathVariable UUID id,
                                          @RequestParam boolean enabled) {
        access.require(principal, AdminWorkspace.SUPER_ADMIN);
        return ApiResponse.ok(banners.publish(id, enabled, principal));
    }

    @PostMapping("/api/v1/admin/home-banners/reorder")
    public ApiResponse<List<BannerDto>> reorder(@AuthenticationPrincipal AdminPrincipal principal,
                                                @Valid @RequestBody ReorderRequest request) {
        access.require(principal, AdminWorkspace.SUPER_ADMIN);
        return ApiResponse.ok(banners.reorder(request.bannerIds(), principal));
    }

    @DeleteMapping("/api/v1/admin/home-banners/{id}")
    public ApiResponse<Void> delete(@AuthenticationPrincipal AdminPrincipal principal, @PathVariable UUID id) {
        access.require(principal, AdminWorkspace.SUPER_ADMIN);
        banners.delete(id, principal);
        return ApiResponse.ok(null, "Home Banner deleted");
    }

    @PostMapping("/api/v1/admin/home-banners/reset")
    public ApiResponse<Void> reset(@AuthenticationPrincipal AdminPrincipal principal) {
        access.require(principal, AdminWorkspace.SUPER_ADMIN);
        banners.reset(principal);
        return ApiResponse.ok(null, "Home Banners reset to the built-in default");
    }

    @PostMapping(value = "/api/v1/admin/home-banners/assets", consumes = MediaType.MULTIPART_FORM_DATA_VALUE)
    public ApiResponse<AssetDto> upload(@AuthenticationPrincipal AdminPrincipal principal,
                                        @RequestParam("file") MultipartFile file) {
        access.require(principal, AdminWorkspace.SUPER_ADMIN);
        CompressedImage image = assets.compress(file);
        byte[] data = image.data();
        UUID id = UUID.randomUUID();
        jdbc.update("INSERT INTO home_banner_assets (id, content_type, size_bytes, data, created_at) "
                        + "VALUES (?, ?, ?, ?, ?)",
                id, image.contentType(), data.length, data, Instant.now());
        return ApiResponse.ok(new AssetDto("/api/v1/home-banners/assets/" + id));
    }

    @GetMapping("/api/v1/home-banners/assets/{id}")
    public ResponseEntity<byte[]> image(@PathVariable UUID id) {
        List<Asset> rows = jdbc.query(
                "SELECT data, content_type FROM home_banner_assets WHERE id = ?",
                (rs, row) -> new Asset(rs.getBytes("data"), rs.getString("content_type")), id);
        if (rows.isEmpty()) throw ApiException.notFound("Home Banner image not found");
        Asset asset = rows.get(0);
        return ResponseEntity.ok()
                .cacheControl(CacheControl.maxAge(Duration.ofDays(30)).cachePublic().immutable())
                .contentType(MediaType.parseMediaType(asset.contentType()))
                .body(asset.data());
    }

    private static String etag(List<BannerDto> data) {
        String versionKey = data.stream().map(b -> b.id() + ":" + b.version())
                .collect(java.util.stream.Collectors.joining("|"));
        try {
            byte[] digest = java.security.MessageDigest.getInstance("SHA-256")
                    .digest(versionKey.getBytes(java.nio.charset.StandardCharsets.UTF_8));
            return "\"" + java.util.HexFormat.of().formatHex(digest) + "\"";
        } catch (java.security.NoSuchAlgorithmException ex) {
            throw new IllegalStateException("SHA-256 is unavailable", ex);
        }
    }

    private record Asset(byte[] data, String contentType) {
    }
}
