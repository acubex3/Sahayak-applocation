package com.sahayak.catalogue.service;

import com.sahayak.catalogue.domain.Sahayak;
import com.sahayak.catalogue.repository.SahayakRepository;
import com.sahayak.common.error.ApiException;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.multipart.MultipartFile;

import java.io.IOException;
import java.io.UncheckedIOException;
import java.util.ArrayList;
import java.util.List;
import java.util.Set;
import java.util.UUID;

/** Photos and videos of a Sahayak's previous work, shown to clients before they book. */
@Service
public class SahayakMediaService {

    static final int MAX_PHOTOS = 10;
    static final int MAX_VIDEOS = 3;
    private static final long MAX_PHOTO_BYTES = 5L * 1024 * 1024;
    private static final long MAX_VIDEO_BYTES = 25L * 1024 * 1024;
    private static final Set<String> PHOTO_TYPES = Set.of("image/jpeg", "image/png", "image/webp");
    private static final Set<String> VIDEO_TYPES = Set.of("video/mp4", "video/quicktime", "video/3gpp", "video/webm");

    private static final int MAX_ABOUT = 600;
    private static final int MAX_SKILLS = 12;
    private static final int MAX_SKILL_LENGTH = 40;

    private final JdbcTemplate jdbc;
    private final SahayakRepository sahayaks;

    public SahayakMediaService(JdbcTemplate jdbc, SahayakRepository sahayaks) {
        this.jdbc = jdbc;
        this.sahayaks = sahayaks;
    }

    public record MediaDto(String id, String kind, String url) {
    }

    public record MediaContent(byte[] data, String contentType) {
    }

    public record AboutRequest(String about, List<String> skills) {
    }

    @Transactional(readOnly = true)
    public List<MediaDto> list(String sahayakId) {
        return jdbc.query("SELECT id, kind FROM sahayak_media WHERE sahayak_id = ? ORDER BY created_at",
                (rs, i) -> new MediaDto(rs.getString("id"), rs.getString("kind"),
                        "/sahayaks/" + sahayakId + "/media/" + rs.getString("id")),
                sahayakId);
    }

    @Transactional
    public MediaDto add(String sahayakId, MultipartFile file) {
        requireSahayak(sahayakId);
        if (file == null || file.isEmpty()) {
            throw ApiException.badRequest("Please choose a photo or video to upload");
        }
        String type = file.getContentType() == null ? "" : file.getContentType().toLowerCase();
        String kind;
        if (PHOTO_TYPES.contains(type)) {
            kind = "PHOTO";
            if (file.getSize() > MAX_PHOTO_BYTES) {
                throw ApiException.badRequest("Photos can be up to 5 MB");
            }
        } else if (VIDEO_TYPES.contains(type)) {
            kind = "VIDEO";
            if (file.getSize() > MAX_VIDEO_BYTES) {
                throw ApiException.badRequest("Videos can be up to 25 MB");
            }
        } else {
            throw ApiException.badRequest("Upload a JPEG, PNG or WebP photo, or an MP4 video");
        }
        Integer count = jdbc.queryForObject(
                "SELECT count(*) FROM sahayak_media WHERE sahayak_id = ? AND kind = ?", Integer.class,
                sahayakId, kind);
        int limit = "PHOTO".equals(kind) ? MAX_PHOTOS : MAX_VIDEOS;
        if (count != null && count >= limit) {
            throw ApiException.badRequest("PHOTO".equals(kind)
                    ? "You can add up to " + MAX_PHOTOS + " photos. Remove one to add another."
                    : "You can add up to " + MAX_VIDEOS + " videos. Remove one to add another.");
        }
        byte[] data;
        try {
            data = file.getBytes();
        } catch (IOException e) {
            throw new UncheckedIOException("Could not read upload", e);
        }
        UUID id = UUID.randomUUID();
        jdbc.update("INSERT INTO sahayak_media (id, sahayak_id, kind, content_type, size_bytes, data) "
                + "VALUES (?, ?, ?, ?, ?, ?)", id, sahayakId, kind, type, data.length, data);
        return new MediaDto(id.toString(), kind, "/sahayaks/" + sahayakId + "/media/" + id);
    }

    @Transactional
    public void remove(String sahayakId, UUID mediaId) {
        int removed = jdbc.update("DELETE FROM sahayak_media WHERE id = ? AND sahayak_id = ?", mediaId, sahayakId);
        if (removed == 0) {
            throw ApiException.notFound("Media not found");
        }
    }

    @Transactional(readOnly = true)
    public MediaContent content(String sahayakId, UUID mediaId) {
        List<MediaContent> rows = jdbc.query(
                "SELECT m.data, m.content_type FROM sahayak_media m JOIN sahayaks s ON s.id = m.sahayak_id "
                        + "WHERE m.id = ? AND m.sahayak_id = ? AND s.listing_status = 'ACTIVE'",
                (rs, i) -> new MediaContent(rs.getBytes("data"), rs.getString("content_type")),
                mediaId, sahayakId);
        if (rows.isEmpty()) {
            throw ApiException.notFound("Media not found");
        }
        return rows.get(0);
    }

    @Transactional
    public void updateAbout(String sahayakId, AboutRequest request) {
        Sahayak sahayak = requireSahayak(sahayakId);
        String about = request.about() == null ? "" : request.about().trim();
        if (about.length() > MAX_ABOUT) {
            throw ApiException.badRequest("About can be up to " + MAX_ABOUT + " characters");
        }
        List<String> skills = new ArrayList<>();
        if (request.skills() != null) {
            for (String raw : request.skills()) {
                String skill = raw == null ? "" : raw.trim();
                if (skill.isEmpty() || skills.contains(skill)) {
                    continue;
                }
                if (skill.length() > MAX_SKILL_LENGTH) {
                    throw ApiException.badRequest("Each skill can be up to " + MAX_SKILL_LENGTH + " characters");
                }
                skills.add(skill);
            }
        }
        if (skills.size() > MAX_SKILLS) {
            throw ApiException.badRequest("You can add up to " + MAX_SKILLS + " skills");
        }
        sahayak.updateProfile(about, skills);
    }

    private Sahayak requireSahayak(String sahayakId) {
        return sahayaks.findById(sahayakId)
                .orElseThrow(() -> ApiException.notFound("Your Sahayak listing is not available yet"));
    }
}
