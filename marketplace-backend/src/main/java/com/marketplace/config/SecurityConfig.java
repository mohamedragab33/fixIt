package com.marketplace.config;

import com.marketplace.shared.security.JwtAuthFilter;
import lombok.RequiredArgsConstructor;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.http.HttpMethod;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.security.authentication.AuthenticationManager;
import org.springframework.security.authentication.AuthenticationProvider;
import org.springframework.security.authentication.dao.DaoAuthenticationProvider;
import org.springframework.security.config.annotation.authentication.configuration.AuthenticationConfiguration;
import org.springframework.security.config.annotation.method.configuration.EnableMethodSecurity;
import org.springframework.security.config.annotation.web.builders.HttpSecurity;
import org.springframework.security.config.annotation.web.configuration.EnableWebSecurity;
import org.springframework.security.config.annotation.web.configurers.AbstractHttpConfigurer;
import org.springframework.security.config.http.SessionCreationPolicy;
import org.springframework.security.core.userdetails.UserDetailsService;
import org.springframework.security.crypto.bcrypt.BCryptPasswordEncoder;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.security.web.AuthenticationEntryPoint;
import org.springframework.security.web.SecurityFilterChain;
import org.springframework.security.web.authentication.UsernamePasswordAuthenticationFilter;
import org.springframework.web.cors.CorsConfiguration;
import org.springframework.web.cors.CorsConfigurationSource;
import org.springframework.web.cors.UrlBasedCorsConfigurationSource;

import java.util.List;

/**
 * Spring Security configuration for the marketplace API.
 *
 * Security model:
 * - STATELESS sessions: No HttpSession is created. JWTs are the only auth
 * mechanism.
 * - CSRF disabled: Safe for stateless REST APIs (no browser cookie sessions to
 * hijack).
 * - JwtAuthFilter runs BEFORE UsernamePasswordAuthenticationFilter.
 *
 * Public routes (no JWT required):
 * - POST /api/auth/** → Login, Register
 * - GET /api/jobs/** → View jobs (browsing without signing in)
 * - /ws/** → WebSocket handshake endpoint
 *
 * Protected routes:
 * - Everything else requires a valid JWT (role checks are done
 * via @PreAuthorize).
 *
 * Method-Level Security (@PreAuthorize) is enabled.
 * Example:
 * @PreAuthorize("hasRole('CLIENT')") → only clients can create a job
 * @PreAuthorize("hasRole('WORKER')") → only workers can place a bid
 */
@Configuration
@EnableWebSecurity
@EnableMethodSecurity // Enables @PreAuthorize / @PostAuthorize on service/controller methods
@RequiredArgsConstructor
public class SecurityConfig {

    private final JwtAuthFilter jwtAuthFilter;
    private final UserDetailsService userDetailsService;

    @Bean
    public SecurityFilterChain securityFilterChain(HttpSecurity http) throws Exception {
        http
                // CSRF not needed for stateless JWT APIs
                .csrf(AbstractHttpConfigurer::disable)

                // CORS — configured below via corsConfigurationSource bean
                .cors(cors -> cors.configurationSource(corsConfigurationSource()))

                // Authorization rules
                .authorizeHttpRequests(auth -> auth
                        // Public auth endpoints
                        .requestMatchers("/api/auth/**").permitAll()
                        // WebSocket handshake — must be permitted before token validation
                        // The STOMP ChannelInterceptor handles per-message auth (Phase 2)
                        .requestMatchers("/ws/**").permitAll()
                        // Allow GET on the main jobs list or a specific job ID
                        .requestMatchers(HttpMethod.GET, "/api/jobs", "/api/jobs/{jobId:[0-9a-fA-F\\-]+}").permitAll()
                        // All other endpoints require authentication
                        .anyRequest().authenticated())

                // Stateless — no HttpSession, no cookies
                .sessionManagement(session -> session.sessionCreationPolicy(SessionCreationPolicy.STATELESS))

                // Wire in our DAO auth provider (email+password with BCrypt)
                .authenticationProvider(authenticationProvider())

                // Insert JWT filter before Spring's default credential filter
                .addFilterBefore(jwtAuthFilter, UsernamePasswordAuthenticationFilter.class)

                // Return 401 (not 403) when JWT is absent or invalid on protected routes.
                .exceptionHandling(ex -> ex
                        .authenticationEntryPoint(unauthorizedEntryPoint()));

        return http.build();
    }

    /**
     * Returns a proper 401 JSON response (RFC 7807 format) when a request
     * hits a protected endpoint without a valid JWT.
     * Without this, Spring Security returns 403 for anonymous requests.
     */
    @Bean
    public AuthenticationEntryPoint unauthorizedEntryPoint() {
        return (request, response, authException) -> {
            response.setStatus(HttpStatus.UNAUTHORIZED.value());
            response.setContentType(MediaType.APPLICATION_JSON_VALUE);
            response.getWriter()
                    .write("""
                            {"type":"about:blank","title":"Unauthorized","status":401,"detail":"Authentication required. Provide a valid Bearer token."}
                            """);
        };
    }

    /**
     * DAO authentication provider:
     * - Uses UserDetailsServiceImpl to load user from DB
     * - Uses BCrypt to verify the submitted password against the stored hash
     */
    @Bean
    public AuthenticationProvider authenticationProvider() {
        DaoAuthenticationProvider provider = new DaoAuthenticationProvider();
        provider.setUserDetailsService(userDetailsService);
        provider.setPasswordEncoder(passwordEncoder());
        return provider;
    }

    /**
     * BCrypt with strength 12 — good balance of security and performance.
     * Strength 10 = ~150ms/hash, strength 12 = ~600ms/hash on modern hardware.
     * This intentional slowness defeats brute-force attacks.
     */
    @Bean
    public PasswordEncoder passwordEncoder() {
        return new BCryptPasswordEncoder(12);
    }

    /**
     * Exposes the AuthenticationManager bean for use in AuthService.login().
     * Required because Spring Boot 3 no longer auto-exposes it.
     */
    @Bean
    public AuthenticationManager authenticationManager(
            AuthenticationConfiguration authConfig) throws Exception {
        return authConfig.getAuthenticationManager();
    }

    /**
     * CORS configuration.
     * For MVP: allow all origins. Lock this down to specific domains before
     * production.
     */
    @Bean
    public CorsConfigurationSource corsConfigurationSource() {
        CorsConfiguration config = new CorsConfiguration();
        config.setAllowedOriginPatterns(List.of("*"));
        config.setAllowedMethods(List.of("GET", "POST", "PUT", "PATCH", "DELETE", "OPTIONS"));
        config.setAllowedHeaders(List.of("*"));
        config.setAllowCredentials(true); // Required for WebSocket + cookie-based upgrades

        UrlBasedCorsConfigurationSource source = new UrlBasedCorsConfigurationSource();
        source.registerCorsConfiguration("/**", config);
        return source;
    }
}
