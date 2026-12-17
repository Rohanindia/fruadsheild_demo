package com.fraudshield.backend.security;

import io.jsonwebtoken.Claims;
import io.jsonwebtoken.Jwts;
import io.jsonwebtoken.security.Keys;
import java.nio.charset.StandardCharsets;
import java.time.Clock;
import java.time.Instant;
import java.util.Date;
import javax.crypto.SecretKey;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;

/**
 * Creates and validates HS256 JSON Web Tokens (JWT) for stateless authentication.
 * Never logs the signing secret or generated tokens.
 */
@Service
public class JwtService {

    private static final int MIN_SECRET_LENGTH = 32;

    private final SecretKey signingKey;
    private final long expirationSeconds;
    private final Clock clock;

    @Autowired
    public JwtService(
            @Value("${fraudshield.jwt.secret:}") String rawSecret,
            @Value("${fraudshield.jwt.expiration-seconds:3600}") long expirationSeconds
    ) {
        this(rawSecret, expirationSeconds, Clock.systemUTC());
    }

    JwtService(String rawSecret, long expirationSeconds, Clock clock) {
        if (rawSecret == null || rawSecret.isBlank()) {
            throw new IllegalStateException(
                    "FRAUDSHIELD_JWT_SECRET must be configured before starting the backend"
            );
        }
        byte[] keyBytes = rawSecret.getBytes(StandardCharsets.UTF_8);
        if (rawSecret.length() < MIN_SECRET_LENGTH || keyBytes.length < MIN_SECRET_LENGTH) {
            throw new IllegalStateException(
                    "FRAUDSHIELD_JWT_SECRET must be at least 32 characters long for HS256"
            );
        }
        if (expirationSeconds <= 0) {
            throw new IllegalStateException("JWT expirationSeconds must be positive");
        }
        this.signingKey = Keys.hmacShaKeyFor(keyBytes);
        this.expirationSeconds = expirationSeconds;
        this.clock = clock;
    }

    /**
     * Generates a signed HS256 JWT with subject = user id, email, role, iat and exp.
     */
    public String generateToken(Long userId, String email, String role) {
        Instant now = clock.instant();
        Instant expiry = now.plusSeconds(expirationSeconds);

        return Jwts.builder()
                .subject(String.valueOf(userId))
                .claim("email", email)
                .claim("role", role)
                .issuedAt(Date.from(now))
                .expiration(Date.from(expiry))
                .signWith(signingKey, Jwts.SIG.HS256)
                .compact();
    }

    /**
     * Verifies signature and expiration, returning the token claims on success.
     */
    public Claims parseAndValidate(String token) {
        return Jwts.parser()
                .clock(() -> Date.from(clock.instant()))
                .verifyWith(signingKey)
                .build()
                .parseSignedClaims(token)
                .getPayload();
    }

    public Long extractUserId(Claims claims) {
        String subject = claims.getSubject();
        if (subject == null || subject.isBlank()) {
            throw new IllegalArgumentException("JWT subject is missing");
        }
        return Long.parseLong(subject);
    }

    public String extractEmail(Claims claims) {
        String email = claims.get("email", String.class);
        if (email == null || email.isBlank()) {
            throw new IllegalArgumentException("JWT email claim is missing");
        }
        return email;
    }

    public String extractRole(Claims claims) {
        String role = claims.get("role", String.class);
        return (role == null || role.isBlank()) ? "USER" : role;
    }

    public long getExpirationSeconds() {
        return expirationSeconds;
    }
}
