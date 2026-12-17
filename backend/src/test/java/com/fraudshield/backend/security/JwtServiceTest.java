package com.fraudshield.backend.security;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

import io.jsonwebtoken.Claims;
import io.jsonwebtoken.ExpiredJwtException;
import io.jsonwebtoken.JwtException;
import io.jsonwebtoken.security.SignatureException;
import java.time.Clock;
import java.time.Instant;
import java.time.ZoneOffset;
import org.junit.jupiter.api.Test;

class JwtServiceTest {

    private static final String TEST_SECRET = "unit-test-jwt-secret-key-at-least-32-chars";
    private static final String OTHER_SECRET = "different-unit-test-secret-key-32-plus-chars";

    @Test
    void rejectsMissingOrShortSecretAtStartup() {
        assertThatThrownBy(() -> new JwtService(null, 3600, Clock.systemUTC()))
                .isInstanceOf(IllegalStateException.class);

        assertThatThrownBy(() -> new JwtService("   ", 3600, Clock.systemUTC()))
                .isInstanceOf(IllegalStateException.class);

        assertThatThrownBy(() -> new JwtService("too-short-secret-31-characters!", 3600, Clock.systemUTC()))
                .isInstanceOf(IllegalStateException.class);
    }

    @Test
    void generatesAndValidatesValidTokenWithExpectedClaims() {
        Instant fixedNow = Instant.parse("2026-12-13T03:00:00Z");
        Clock fixedClock = Clock.fixed(fixedNow, ZoneOffset.UTC);
        JwtService jwtService = new JwtService(TEST_SECRET, 3600, fixedClock);

        String token = jwtService.generateToken(1001L, "aarav@example.com", "USER");
        Claims claims = jwtService.parseAndValidate(token);

        assertThat(jwtService.extractUserId(claims)).isEqualTo(1001L);
        assertThat(jwtService.extractEmail(claims)).isEqualTo("aarav@example.com");
        assertThat(jwtService.extractRole(claims)).isEqualTo("USER");
        assertThat(claims.getIssuedAt().toInstant()).isEqualTo(fixedNow);
        assertThat(claims.getExpiration().toInstant()).isEqualTo(fixedNow.plusSeconds(3600));
    }

    @Test
    void rejectsExpiredToken() {
        Instant twoHoursAgo = Instant.now().minusSeconds(7200);
        JwtService pastClockService = new JwtService(TEST_SECRET, 3600, Clock.fixed(twoHoursAgo, ZoneOffset.UTC));
        JwtService currentService = new JwtService(TEST_SECRET, 3600, Clock.systemUTC());

        String expiredToken = pastClockService.generateToken(1001L, "aarav@example.com", "USER");

        assertThatThrownBy(() -> currentService.parseAndValidate(expiredToken))
                .isInstanceOf(ExpiredJwtException.class);
    }

    @Test
    void rejectsTamperedToken() {
        JwtService jwtService = new JwtService(TEST_SECRET, 3600, Clock.systemUTC());
        String token = jwtService.generateToken(1001L, "aarav@example.com", "USER");

        String[] parts = token.split("\\.");
        assertThat(parts).hasSize(3);
        char mutatedChar = parts[1].charAt(0) == 'a' ? 'b' : 'a';
        String tamperedToken = parts[0] + "." + mutatedChar + parts[1].substring(1) + "." + parts[2];

        assertThatThrownBy(() -> jwtService.parseAndValidate(tamperedToken))
                .isInstanceOf(JwtException.class);
    }

    @Test
    void rejectsTokenSignedWithDifferentSecret() {
        JwtService issuerService = new JwtService(TEST_SECRET, 3600, Clock.systemUTC());
        JwtService verifierWithWrongSecret = new JwtService(OTHER_SECRET, 3600, Clock.systemUTC());

        String token = issuerService.generateToken(1001L, "aarav@example.com", "USER");

        assertThatThrownBy(() -> verifierWithWrongSecret.parseAndValidate(token))
                .isInstanceOf(SignatureException.class);
    }
}
