package com.sahayak.auth.web;

import com.sahayak.auth.service.ProfileService;
import lombok.RequiredArgsConstructor;
import org.springframework.core.io.Resource;
import org.springframework.http.CacheControl;
import org.springframework.http.MediaTypeFactory;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.util.UUID;

@RestController
@RequestMapping("/api/v1/auth/partners")
@RequiredArgsConstructor
public class PartnerPhotoController {

    private final ProfileService profiles;

    @GetMapping("/{id}/photo")
    public ResponseEntity<Resource> photo(@PathVariable UUID id) {
        Resource photo = profiles.publicPartnerPhoto(id);
        return ResponseEntity.ok()
                .cacheControl(CacheControl.noStore())
                .contentType(MediaTypeFactory.getMediaType(photo).orElseThrow())
                .body(photo);
    }
}
