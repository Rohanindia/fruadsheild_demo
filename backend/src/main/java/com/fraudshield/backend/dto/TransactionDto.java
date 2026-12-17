package com.fraudshield.backend.dto;

import com.fraudshield.backend.entity.RiskLevel;
import com.fraudshield.backend.entity.TransactionType;
import java.math.BigDecimal;
import java.time.Instant;

/**
 * Summary transaction payload matching Flutter's {@code Transaction} model.
 */
public class TransactionDto {

    private final String id;
    private final TransactionType type;
    private final BigDecimal amount;
    private final Instant dateTime;
    private final RiskLevel riskLevel;
    private final boolean reviewed;

    public TransactionDto(
            String id,
            TransactionType type,
            BigDecimal amount,
            Instant dateTime,
            RiskLevel riskLevel,
            boolean reviewed
    ) {
        this.id = id;
        this.type = type;
        this.amount = amount;
        this.dateTime = dateTime;
        this.riskLevel = riskLevel;
        this.reviewed = reviewed;
    }

    public String getId() {
        return id;
    }

    public TransactionType getType() {
        return type;
    }

    public BigDecimal getAmount() {
        return amount;
    }

    public Instant getDateTime() {
        return dateTime;
    }

    public RiskLevel getRiskLevel() {
        return riskLevel;
    }

    public boolean isReviewed() {
        return reviewed;
    }
}
