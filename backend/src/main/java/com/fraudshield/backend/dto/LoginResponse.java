package com.fraudshield.backend.dto;

/**
 * Response body for {@code POST /api/auth/login}, matching {@code docs/API_CONTRACT.md}.
 */
public class LoginResponse {

    private final String accessToken;
    private final String tokenType;
    private final long expiresInSeconds;
    private final LoginUserDto user;

    public LoginResponse(String accessToken, String tokenType, long expiresInSeconds, LoginUserDto user) {
        this.accessToken = accessToken;
        this.tokenType = tokenType;
        this.expiresInSeconds = expiresInSeconds;
        this.user = user;
    }

    public String getAccessToken() {
        return accessToken;
    }

    public String getTokenType() {
        return tokenType;
    }

    public long getExpiresInSeconds() {
        return expiresInSeconds;
    }

    public LoginUserDto getUser() {
        return user;
    }

    /**
     * Never prints the JWT token.
     */
    @Override
    public String toString() {
        return "LoginResponse{"
                + "tokenType='" + tokenType + '\''
                + ", expiresInSeconds=" + expiresInSeconds
                + ", userId='" + (user != null ? user.getId() : null) + '\''
                + '}';
    }
}
