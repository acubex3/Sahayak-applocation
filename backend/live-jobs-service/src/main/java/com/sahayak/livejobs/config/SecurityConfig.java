package com.sahayak.livejobs.config;

import com.fasterxml.jackson.databind.ObjectMapper;
import com.sahayak.common.api.ApiResponse;
import com.sahayak.livejobs.security.JwtAuthenticationFilter;
import com.sahayak.livejobs.security.JwtVerifier;
import jakarta.servlet.http.HttpServletResponse;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.http.HttpMethod;
import org.springframework.http.MediaType;
import org.springframework.security.config.annotation.web.builders.HttpSecurity;
import org.springframework.security.config.annotation.web.configuration.EnableWebSecurity;
import org.springframework.security.config.annotation.web.configurers.AbstractHttpConfigurer;
import org.springframework.security.config.http.SessionCreationPolicy;
import org.springframework.security.web.SecurityFilterChain;
import org.springframework.security.web.authentication.UsernamePasswordAuthenticationFilter;

import java.io.IOException;

@Configuration
@EnableWebSecurity
public class SecurityConfig {

    @Bean
    SecurityFilterChain filterChain(HttpSecurity http, JwtVerifier verifier, ObjectMapper mapper) throws Exception {
        http
                .csrf(AbstractHttpConfigurer::disable)
                .httpBasic(AbstractHttpConfigurer::disable)
                .formLogin(AbstractHttpConfigurer::disable)
                .sessionManagement(s -> s.sessionCreationPolicy(SessionCreationPolicy.STATELESS))
                .authorizeHttpRequests(auth -> auth
                        .requestMatchers("/actuator/health").permitAll()
                        .requestMatchers("/internal/v1/admin/live-job-categories/import").permitAll()
                        .requestMatchers(HttpMethod.GET, "/api/v1/live-jobs/blocked-users")
                        .hasAnyRole("CUSTOMER", "SAHAYAK")
                        .requestMatchers(HttpMethod.POST, "/api/v1/live-jobs/blocked-users/*/unblock")
                        .hasAnyRole("CUSTOMER", "SAHAYAK")
                        .requestMatchers(HttpMethod.POST, "/api/v1/live-jobs/*/block")
                        .hasAnyRole("CUSTOMER", "SAHAYAK")
                        .requestMatchers(HttpMethod.GET, "/api/v1/live-jobs/my-posted",
                                "/api/v1/live-jobs/my-work", "/api/v1/live-jobs/*/applicants")
                        .hasAnyRole("CUSTOMER", "SAHAYAK")
                        .requestMatchers(HttpMethod.GET, "/api/v1/live-jobs/earnings",
                                "/api/v1/live-jobs/worker-billing")
                        .hasRole("SAHAYAK")
                        .requestMatchers(HttpMethod.POST, "/api/v1/live-jobs/*/accept",
                                "/api/v1/live-jobs/assignments/*/complete")
                        .hasAnyRole("CUSTOMER", "SAHAYAK")
                        .requestMatchers(HttpMethod.POST, "/api/v1/live-jobs")
                        .hasAnyRole("CUSTOMER", "SAHAYAK")
                        .requestMatchers(HttpMethod.POST, "/api/v1/live-jobs/*/cancel")
                        .hasAnyRole("CUSTOMER", "SAHAYAK")
                        .requestMatchers(HttpMethod.GET, "/api/v1/live-jobs", "/api/v1/live-jobs/",
                                "/api/v1/live-jobs/categories", "/api/v1/live-jobs/*").permitAll()
                        .anyRequest().authenticated())
                .exceptionHandling(e -> e.authenticationEntryPoint(
                        (request, response, ex) -> writeUnauthorized(response, mapper)))
                .addFilterBefore(new JwtAuthenticationFilter(verifier), UsernamePasswordAuthenticationFilter.class);
        return http.build();
    }

    private static void writeUnauthorized(HttpServletResponse response, ObjectMapper mapper) throws IOException {
        response.setStatus(HttpServletResponse.SC_UNAUTHORIZED);
        response.setContentType(MediaType.APPLICATION_JSON_VALUE);
        mapper.writeValue(response.getOutputStream(), ApiResponse.error("Please log in to continue"));
    }
}
