package com.marketplace.shared.security;

import io.jsonwebtoken.Claims;
import io.jsonwebtoken.JwtException;
import io.jsonwebtoken.Jwts;
import io.jsonwebtoken.security.Keys;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.security.core.userdetails.UserDetails;
import org.springframework.stereotype.Service;

import javax.crypto.SecretKey;
import java.nio.charset.StandardCharsets;
import java.util.Date;
import java.util.HashMap;
import java.util.Map;
import java.util.UUID;
import java.util.function.Function;

/**
 * Stateless JWT service using JJWT 0.12.x API.
 *
 * Algorithm: HMAC-SHA256 (HS256)
 * Claims stored in the token:
 * - sub : user email (the Spring Security principal name)
 * - id : user UUID (avoids DB lookup for user ID in WebSocket auth)
 * - role : user role (CLIENT / WORKER — avoids DB lookup for authorization)
 * - iat : issued-at timestamp
 * - exp : expiry timestamp
 *
 * Why store `id` and `role` in the token?
 * In WebSocket handlers, we receive the JWT but NOT the full UserDetails.
 * Embedding the UUID and role lets us avoid a DB query on every WebSocket
 * message.
 */
@Slf4j
@Service
public class JwtService {

    private final SecretKey signingKey;
    private final long expirationMs;

    public JwtService(
            @Value("${app.jwt.secret}") String secret,
            @Value("${app.jwt.expiration-ms}") long expirationMs) {

        // Keys.hmacShaKeyFor requires at least 256 bits (32 bytes) for HS256
        this.signingKey = Keys.hmacShaKeyFor(secret.getBytes(StandardCharsets.UTF_8));
        this.expirationMs = expirationMs;
    }

    // ------------------------------------------------------------------
    // Token Generation
    // ------------------------------------------------------------------

    /**
     * Generates a signed JWT for the given user.
     *
     * @param userDetails Spring Security UserDetails (principal = email)
     * @param userId      The user's UUID — embedded in claims
     * @param role        The user's role string — embedded in claims
     * @return Compact, signed JWT string
     */
    public String generateToken(UserDetails userDetails, UUID userId, String role) {
        Map<String, Object> extraClaims = new HashMap<>();
        extraClaims.put("id", userId.toString());
        extraClaims.put("role", role);
        return buildToken(userDetails.getUsername(), extraClaims);
    }

    private String buildToken(String subject, Map<String, Object> extraClaims) {
        long now = System.currentTimeMillis();
        return Jwts.builder()
                .claims(extraClaims)
                .subject(subject)
                .issuedAt(new Date(now))
                .expiration(new Date(now + expirationMs))
                .signWith(signingKey)
                .compact();
    }

    // ------------------------------------------------------------------
    // Token Validation
    // ------------------------------------------------------------------

    /**
     * Validates a token against a UserDetails object.
     * Checks: signature valid + subject matches + not expired.
     */
    public boolean isTokenValid(String token, UserDetails userDetails) {
        try {
            final String username = extractUsername(token);
            return username.equals(userDetails.getUsername()) && !isTokenExpired(token);
        } catch (JwtException | IllegalArgumentException e) {
            log.warn("JWT validation failed: {}", e.getMessage());
            return false;
        }
    }

    // ------------------------------------------------------------------
    // Claims Extraction
    // ------------------------------------------------------------------

    public String extractUsername(String token) {
        return extractClaim(token, Claims::getSubject);
    }

    public UUID extractUserId(String token) {
        String id = extractClaim(token, claims -> claims.get("id", String.class));
        return UUID.fromString(id);
    }

    public String extractRole(String token) {
        return extractClaim(token, claims -> claims.get("role", String.class));
    }

    private boolean isTokenExpired(String token) {
        return extractExpiration(token).before(new Date());
    }

    private Date extractExpiration(String token) {
        return extractClaim(token, Claims::getExpiration);
    }

    public <T> T extractClaim(String token, Function<Claims, T> claimsResolver) {
        final Claims claims = extractAllClaims(token);
        return claimsResolver.apply(claims);
    }

    private Claims extractAllClaims(String token) {
        // parseSignedClaims throws JwtException if signature or expiry is invalid
        return Jwts.parser()
                .verifyWith(signingKey)
                .build()
                .parseSignedClaims(token)
                .getPayload();
    }
}
