package com.fraudshield.backend.dto;

/**
 * Response body for {@code GET /api/users/me}.
 * Never exposes {@code passwordHash}.
 */
public class UserProfileResponse {

    private final String id;
    private final String fullName;
    private final String email;
    private final String mobile;
    private final String role;

    public UserProfileResponse(String id, String fullName, String email, String mobile) {
        this(id, fullName, email, mobile, "USER");
    }

    public UserProfileResponse(String id, String fullName, String email, String mobile, String role) {
        this.role = role;
        this.id = id;
        this.fullName = fullName;
        this.email = email;
        this.mobile = mobile;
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

    /** {@code USER} or {@code ADMIN}. */
    public String getRole() {
        return role;
    }
}
