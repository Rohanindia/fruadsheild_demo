package com.fraudshield.backend.dto;

import jakarta.validation.constraints.NotNull;

/**
 * Request body for {@code PATCH} / {@code PUT /api/transactions/{id}/review}.
 */
public class UpdateReviewedRequest {

    @NotNull(message = "Reviewed status is required")
    private Boolean reviewed;

    public UpdateReviewedRequest() {
    }

    public UpdateReviewedRequest(Boolean reviewed) {
        this.reviewed = reviewed;
    }

    public Boolean getReviewed() {
        return reviewed;
    }

    public void setReviewed(Boolean reviewed) {
        this.reviewed = reviewed;
    }
}
