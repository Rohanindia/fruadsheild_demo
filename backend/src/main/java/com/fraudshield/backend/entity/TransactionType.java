package com.fraudshield.backend.entity;

import com.fasterxml.jackson.annotation.JsonCreator;
import com.fasterxml.jackson.annotation.JsonValue;

/**
 * PaySim-aligned transaction types matching Flutter's {@code TransactionType}
 * and {@code docs/API_CONTRACT.md}.
 */
public enum TransactionType {
    PAYMENT("payment"),
    TRANSFER("transfer"),
    CASH_OUT("cashOut"),
    CASH_IN("cashIn"),
    DEBIT("debit");

    private final String value;

    TransactionType(String value) {
        this.value = value;
    }

    @JsonValue
    public String getValue() {
        return value;
    }

    @JsonCreator
    public static TransactionType fromValue(String raw) {
        if (raw == null) {
            throw new IllegalArgumentException("Transaction type is required");
        }
        String trimmed = raw.trim();
        for (TransactionType type : values()) {
            if (type.value.equals(trimmed)) {
                return type;
            }
        }
        throw new IllegalArgumentException(
                "Invalid transaction type '" + trimmed
                        + "'. Expected one of: payment, transfer, cashOut, cashIn, debit"
        );
    }
}
