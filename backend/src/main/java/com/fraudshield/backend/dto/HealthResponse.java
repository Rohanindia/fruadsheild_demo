package com.fraudshield.backend.dto;

/**
 * Response body for {@code GET /api/health}.
 */
public class HealthResponse {

    private final String status;

    public HealthResponse(String status) {
        this.status = status;
    }

    public String getStatus() {
        return status;
    }
}
