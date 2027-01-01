package com.sahayak.auth.security;

import com.fasterxml.jackson.databind.ObjectMapper;
import com.sahayak.common.api.ApiResponse;
import jakarta.servlet.FilterChain;
import jakarta.servlet.ServletException;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import org.springframework.http.MediaType;
import org.springframework.stereotype.Component;
import org.springframework.web.filter.OncePerRequestFilter;

import java.io.IOException;
import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import java.util.ArrayDeque;
import java.util.Deque;
import java.util.Map;
import java.util.concurrent.ConcurrentHashMap;

@Component
public class AuthRateLimitFilter extends OncePerRequestFilter {
    private static final int LOGIN_LIMIT = 10;
    private static final int OTP_SEND_LIMIT = 5;
    private static final int OTP_VERIFY_LIMIT = 10;

    private final Clock clock;
    private final ObjectMapper objectMapper;
    private final Map<String, Deque<Instant>> attempts = new ConcurrentHashMap<>();

    public AuthRateLimitFilter(ObjectMapper objectMapper) {
        this.clock = Clock.systemUTC();
        this.objectMapper = objectMapper;
    }

    @Override
    protected void doFilterInternal(HttpServletRequest request,
                                    HttpServletResponse response,
                                    FilterChain chain)
            throws ServletException, IOException {
        String path = request.getRequestURI();
        Limit limit = limitFor(path);
        if (limit != null) {
            String key = clientIp(request) + ":" + path;
            if (!allow(key, limit.count, limit.window)) {
                response.setStatus(429);
                response.setContentType(MediaType.APPLICATION_JSON_VALUE);
                objectMapper.writeValue(
                        response.getOutputStream(),
                        ApiResponse.error("Too many attempts. Please wait and try again."));
                return;
            }
        }
        chain.doFilter(request, response);
    }

    private Limit limitFor(String path) {
        if (path.endsWith("/auth/login")) return new Limit(LOGIN_LIMIT, Duration.ofMinutes(1));
        if (path.endsWith("/auth/otp/send")) return new Limit(OTP_SEND_LIMIT, Duration.ofMinutes(5));
        if (path.endsWith("/auth/otp/verify")) return new Limit(OTP_VERIFY_LIMIT, Duration.ofMinutes(5));
        return null;
    }

    private boolean allow(String key, int limit, Duration window) {
        Instant now = clock.instant();
        Deque<Instant> deque = attempts.computeIfAbsent(key, ignored -> new ArrayDeque<>());
        synchronized (deque) {
            while (!deque.isEmpty() && deque.peekFirst().isBefore(now.minus(window))) {
                deque.removeFirst();
            }
            if (deque.size() >= limit) return false;
            deque.addLast(now);
            return true;
        }
    }

    private String clientIp(HttpServletRequest request) {
        String forwarded = request.getHeader("X-Forwarded-For");
        if (forwarded != null && !forwarded.isBlank()) {
            return forwarded.split(",")[0].trim();
        }
        return request.getRemoteAddr();
    }

    private record Limit(int count, Duration window) {
    }
}
