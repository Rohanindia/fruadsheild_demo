package com.fraudshield.backend.entity;

import com.fasterxml.jackson.annotation.JsonCreator;
import com.fasterxml.jackson.annotation.JsonValue;

/**
 * Risk classification levels matching Flutter's {@code RiskLevel}.
 */
public enum RiskLevel {
    LOW("low"),
    MEDIUM("medium"),
    HIGH("high");

    private final String value;

    RiskLevel(String value) {
        this.value = value;
    }

    @JsonValue
    public String getValue() {
        return value;
    }

    @JsonCreator
    public static RiskLevel fromValue(String raw) {
        if (raw == null) {
            throw new IllegalArgumentException("Risk level is required");
        }
        String normalized = raw.trim().toLowerCase();
        for (RiskLevel level : values()) {
            if (level.value.equals(normalized)) {
                return level;
            }
        }
        throw new IllegalArgumentException(
                "Invalid riskLevel '" + raw.trim() + "'. Expected one of: low, medium, high"
        );
    }
}
