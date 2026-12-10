package com.sahayak.auth.security;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.sahayak.common.error.ApiException;
import io.jsonwebtoken.Claims;
import io.jsonwebtoken.Jws;
import io.jsonwebtoken.JwtException;
import io.jsonwebtoken.Jwts;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Component;

import java.io.ByteArrayInputStream;
import java.io.IOException;
import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.security.PublicKey;
import java.security.cert.CertificateFactory;
import java.security.cert.X509Certificate;
import java.nio.charset.StandardCharsets;
import java.time.Duration;
import java.time.Instant;
import java.util.Date;
import java.util.HashMap;
import java.util.Iterator;
import java.util.Map;

/**
 * Verifies the Firebase ID token the app receives after the user enters the SMS code, and returns
 * the phone number Firebase verified. Signatures are checked against Google's published certificates.
 */
@Component
public class FirebasePhoneVerifier {

    private static final URI CERTS = URI.create(
            "https://www.googleapis.com/robot/v1/metadata/x509/securetoken@system.gserviceaccount.com");
    private static final Duration KEY_TTL = Duration.ofHours(1);
    private static final Duration MAX_AUTH_AGE = Duration.ofMinutes(10);

    private final String projectId;
    private final ObjectMapper objectMapper;
    private final HttpClient httpClient = HttpClient.newBuilder().connectTimeout(Duration.ofSeconds(5)).build();

    private volatile Map<String, PublicKey> keys = Map.of();
    private volatile Instant keysFetchedAt = Instant.EPOCH;

    public FirebasePhoneVerifier(@Value("${sahayak.firebase.project-id:sahayak-4a2b3}") String projectId,
                                 ObjectMapper objectMapper) {
        this.projectId = projectId;
        this.objectMapper = objectMapper;
    }

    /** Returns the verified 10-digit Indian mobile number, or throws 401 if the token is not acceptable. */
    public String verifiedMobile(String idToken) {
        Claims claims = parse(idToken);
        if (!projectId.equals(claims.getAudience().stream().findFirst().orElse(null))
                || !("https://securetoken.google.com/" + projectId).equals(claims.getIssuer())) {
            throw invalid();
        }
        if (claims.getSubject() == null || claims.getSubject().isBlank()) {
            throw invalid();
        }
        Object authTime = claims.get("auth_time");
        if (!(authTime instanceof Number seconds)
                || Instant.ofEpochSecond(seconds.longValue()).isBefore(Instant.now().minus(MAX_AUTH_AGE))) {
            throw ApiException.unauthorized("Phone verification expired. Please verify your number again.");
        }
        Object firebase = claims.get("firebase");
        if (!(firebase instanceof Map<?, ?> info) || !"phone".equals(info.get("sign_in_provider"))) {
            throw invalid();
        }
        String phone = claims.get("phone_number", String.class);
        if (phone == null || !phone.matches("\\+91[6-9]\\d{9}")) {
            throw ApiException.unauthorized("Only Indian mobile numbers (+91) can be verified");
        }
        return phone.substring(3);
    }

    private Claims parse(String idToken) {
        try {
            Jws<Claims> jws = Jwts.parser()
                    .keyLocator(header -> publicKey((String) header.get("kid")))
                    .clockSkewSeconds(60)
                    .build()
                    .parseSignedClaims(idToken);
            if (!"RS256".equals(jws.getHeader().get("alg"))) {
                throw invalid();
            }
            return jws.getPayload();
        } catch (JwtException | IllegalArgumentException e) {
            throw invalid();
        }
    }

    private PublicKey publicKey(String kid) {
        PublicKey key = keys.get(kid);
        if (key == null || keysFetchedAt.plus(KEY_TTL).isBefore(Instant.now())) {
            refreshKeys();
            key = keys.get(kid);
        }
        if (key == null) {
            throw new JwtException("Unknown signing key");
        }
        return key;
    }

    private synchronized void refreshKeys() {
        if (keysFetchedAt.plus(Duration.ofSeconds(30)).isAfter(Instant.now())) {
            return;
        }
        HttpRequest request = HttpRequest.newBuilder(CERTS).timeout(Duration.ofSeconds(10)).GET().build();
        try {
            HttpResponse<String> response = httpClient.send(request, HttpResponse.BodyHandlers.ofString());
            if (response.statusCode() != 200) {
                throw unavailable();
            }
            JsonNode root = objectMapper.readTree(response.body());
            CertificateFactory factory = CertificateFactory.getInstance("X.509");
            Map<String, PublicKey> fresh = new HashMap<>();
            for (Iterator<Map.Entry<String, JsonNode>> it = root.fields(); it.hasNext(); ) {
                Map.Entry<String, JsonNode> entry = it.next();
                X509Certificate cert = (X509Certificate) factory.generateCertificate(
                        new ByteArrayInputStream(entry.getValue().asText().getBytes(StandardCharsets.UTF_8)));
                fresh.put(entry.getKey(), cert.getPublicKey());
            }
            keys = Map.copyOf(fresh);
            keysFetchedAt = Instant.now();
        } catch (IOException | java.security.GeneralSecurityException e) {
            throw unavailable();
        } catch (InterruptedException e) {
            Thread.currentThread().interrupt();
            throw unavailable();
        }
    }

    private static ApiException invalid() {
        return ApiException.unauthorized("Phone verification failed. Please try again.");
    }

    private static ApiException unavailable() {
        return new ApiException(HttpStatus.SERVICE_UNAVAILABLE, "Phone verification is temporarily unavailable");
    }
}
