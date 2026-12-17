package com.fraudshield.backend.dto;

import java.time.Instant;

/**
 * Response body for {@code POST /api/auth/register}.
 * Intentionally omits password and passwordHash.
 */
public class RegisterResponse {

    private final String id;
    private final String fullName;
    private final String email;
    private final String mobile;
    private final Instant createdAt;

    public RegisterResponse(String id, String fullName, String email, String mobile, Instant createdAt) {
        this.id = id;
        this.fullName = fullName;
        this.email = email;
        this.mobile = mobile;
        this.createdAt = createdAt;
    }

    public String getId() {
        return id;
    }

    public String getFullName() {
        return fullName;
    }

    public String getEmail() {
        return email;
    }

    public String getMobile() {
        return mobile;
    }

    public Instant getCreatedAt() {
        return createdAt;
    }
}
