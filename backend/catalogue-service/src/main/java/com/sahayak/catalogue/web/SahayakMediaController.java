package com.sahayak.catalogue.web;

import com.sahayak.catalogue.service.SahayakMediaService;
import com.sahayak.catalogue.service.SahayakMediaService.AboutRequest;
import com.sahayak.catalogue.service.SahayakMediaService.MediaContent;
import com.sahayak.catalogue.service.SahayakMediaService.MediaDto;
import com.sahayak.common.api.ApiResponse;
import org.springframework.http.CacheControl;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.multipart.MultipartFile;

import java.time.Duration;
import java.util.List;
import java.util.UUID;

@RestController
@RequestMapping("/api/v1/sahayaks")
public class SahayakMediaController {

    private final SahayakMediaService media;

    public SahayakMediaController(SahayakMediaService media) {
        this.media = media;
    }

    @GetMapping("/{id}/media")
    public ApiResponse<List<MediaDto>> list(@PathVariable String id) {
        return ApiResponse.ok(media.list(id));
    }

    @GetMapping("/{id}/media/{mediaId}")
    public ResponseEntity<byte[]> content(@PathVariable String id, @PathVariable UUID mediaId) {
        MediaContent content = media.content(id, mediaId);
        return ResponseEntity.ok()
                .cacheControl(CacheControl.maxAge(Duration.ofDays(30)).cachePublic())
                .contentType(MediaType.parseMediaType(content.contentType()))
                .body(content.data());
    }

    @PostMapping(value = "/me/media", consumes = MediaType.MULTIPART_FORM_DATA_VALUE)
    public ApiResponse<MediaDto> upload(Authentication authentication, @RequestParam("file") MultipartFile file) {
        return ApiResponse.ok(media.add(authentication.getName(), file));
    }

    @DeleteMapping("/me/media/{mediaId}")
    public ApiResponse<Void> remove(Authentication authentication, @PathVariable UUID mediaId) {
        media.remove(authentication.getName(), mediaId);
        return ApiResponse.ok(null, "Removed");
    }

    @PutMapping("/me/about")
    public ApiResponse<Void> about(Authentication authentication, @RequestBody AboutRequest request) {
        media.updateAbout(authentication.getName(), request);
        return ApiResponse.ok(null, "Profile updated");
    }
}
