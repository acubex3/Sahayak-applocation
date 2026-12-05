package com.sahayak.admin.security;

import com.sahayak.admin.security.AdminJwtService.AdminPrincipal;
import com.sahayak.common.error.ApiException;
import jakarta.servlet.FilterChain;
import jakarta.servlet.ServletException;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;
import org.springframework.security.core.authority.SimpleGrantedAuthority;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.web.filter.OncePerRequestFilter;

import java.io.IOException;
import java.util.List;

public class AdminAuthFilter extends OncePerRequestFilter {

    private static final String BEARER = "Bearer ";

    private final AdminJwtService jwt;

    public AdminAuthFilter(AdminJwtService jwt) {
        this.jwt = jwt;
    }

    @Override
    protected void doFilterInternal(HttpServletRequest request, HttpServletResponse response, FilterChain chain)
            throws ServletException, IOException {
        String header = request.getHeader("Authorization");
        if (header != null && header.startsWith(BEARER)) {
            try {
                AdminPrincipal principal = jwt.parse(header.substring(BEARER.length()).trim());
                SecurityContextHolder.getContext().setAuthentication(new UsernamePasswordAuthenticationToken(
                        principal, null, List.of(new SimpleGrantedAuthority("ROLE_ADMIN"))));
            } catch (ApiException ignored) {
                // Leave the context empty; the entry point returns 401.
            }
        }
        chain.doFilter(request, response);
    }
}
