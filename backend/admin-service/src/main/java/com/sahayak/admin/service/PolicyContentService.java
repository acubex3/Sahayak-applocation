package com.sahayak.admin.service;

import com.sahayak.common.error.ApiException;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Instant;
import java.util.List;
import java.util.UUID;

@Service
public class PolicyContentService {
    public record Document(String id, String title, String content, String status, long version,
                           Instant publishedAt, Instant updatedAt) {}
    public record PublishedDocument(String id, String title, String content, long version,
                                    Instant publishedAt) {}

    private final JdbcTemplate jdbc;

    public PolicyContentService(JdbcTemplate jdbc) {
        this.jdbc = jdbc;
    }

    public List<Document> listAdmin() {
        return jdbc.query("SELECT document_key, title, draft_content, published_content, published_title, version, "
                        + "published_at, updated_at FROM admin_policy_content ORDER BY title",
                (rs, row) -> new Document(rs.getString("document_key"), rs.getString("title"),
                        rs.getString("draft_content"),
                        isCurrentPublication(rs.getString("published_content"), rs.getString("draft_content"),
                                rs.getString("published_title"), rs.getString("title")) ? "PUBLISHED" : "DRAFT",
                        rs.getLong("version"), rs.getTimestamp("published_at") == null ? null
                        : rs.getTimestamp("published_at").toInstant(), rs.getTimestamp("updated_at").toInstant()));
    }

    public List<PublishedDocument> listPublished() {
        return jdbc.query("SELECT document_key, published_title, published_content, version, published_at "
                        + "FROM admin_policy_content WHERE published_content IS NOT NULL ORDER BY title",
                (rs, row) -> new PublishedDocument(rs.getString("document_key"), rs.getString("published_title"),
                        rs.getString("published_content"), rs.getLong("version"),
                        rs.getTimestamp("published_at").toInstant()));
    }

    @Transactional
    public Document create(String title, String content) {
        String cleanTitle = required(title, "Document title is required", 160);
        String value = content == null ? "" : content;
        if (value.length() > 200_000) throw ApiException.badRequest("Policy content must be under 200 KB");
        String key = UUID.randomUUID().toString();
        Instant now = Instant.now();
        jdbc.update("INSERT INTO admin_policy_content (id, document_key, title, draft_content, created_at, updated_at) "
                        + "VALUES (?, ?, ?, ?, ?, ?)",
                UUID.randomUUID(), key, cleanTitle, value, now, now);
        return find(key);
    }

    @Transactional
    public Document save(String id, String title, String content, boolean publish) {
        find(id);
        String cleanTitle = required(title, "Document title is required", 160);
        String value = content == null ? "" : content;
        if (value.length() > 200_000) throw ApiException.badRequest("Policy content must be under 200 KB");
        Instant now = Instant.now();
        if (publish) {
            jdbc.update("UPDATE admin_policy_content SET title = ?, draft_content = ?, "
                            + "published_content = ?, published_title = ?, version = version + 1, published_at = ?, updated_at = ? "
                            + "WHERE document_key = ?",
                    cleanTitle, value, value, cleanTitle, now, now, id);
        } else {
            jdbc.update("UPDATE admin_policy_content SET title = ?, draft_content = ?, updated_at = ? "
                            + "WHERE document_key = ?", cleanTitle, value, now, id);
        }
        return find(id);
    }

    public void requireExists(String id) {
        find(id);
    }

    private Document find(String id) {
        return jdbc.query("SELECT document_key, title, draft_content, published_content, published_title, version, "
                        + "published_at, updated_at FROM admin_policy_content WHERE document_key = ?",
                (rs, row) -> new Document(rs.getString("document_key"), rs.getString("title"),
                        rs.getString("draft_content"),
                        isCurrentPublication(rs.getString("published_content"), rs.getString("draft_content"),
                                rs.getString("published_title"), rs.getString("title")) ? "PUBLISHED" : "DRAFT",
                        rs.getLong("version"), rs.getTimestamp("published_at") == null ? null
                        : rs.getTimestamp("published_at").toInstant(), rs.getTimestamp("updated_at").toInstant()),
                id).stream().findFirst().orElseThrow(() -> ApiException.notFound("Policy document not found"));
    }

    private static boolean isCurrentPublication(String published, String draft, String publishedTitle, String title) {
        return published != null && published.equals(draft) && title.equals(publishedTitle);
    }

    private static String required(String value, String message, int maxLength) {
        if (value == null || value.isBlank() || value.trim().length() > maxLength) {
            throw ApiException.badRequest(message);
        }
        return value.trim();
    }
}
