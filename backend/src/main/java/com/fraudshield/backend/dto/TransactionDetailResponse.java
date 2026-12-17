package com.fraudshield.backend.dto;

import com.fraudshield.backend.entity.RiskLevel;
import com.fraudshield.backend.entity.TransactionType;
import java.math.BigDecimal;
import java.time.Instant;
import java.util.Collections;
import java.util.List;

/**
 * Full transaction detail response for {@code GET /api/transactions/{id}}.
 * Always includes {@code modelName} so demo-stub outputs are clearly distinguished from ML.
 */
public class TransactionDetailResponse {

    private final String id;
    private final TransactionType type;
    private final BigDecimal amount;
    private final Instant dateTime;
    private final RiskLevel riskLevel;
    private final boolean reviewed;
    private final String explanation;
    private final List<String> indicators;
    private final String modelName;
    private final BigDecimal riskScore;

    public TransactionDetailResponse(
            String id,
            TransactionType type,
            BigDecimal amount,
            Instant dateTime,
            RiskLevel riskLevel,
            boolean reviewed,
            String explanation,
            List<String> indicators,
            String modelName,
            BigDecimal riskScore
    ) {
        this.riskScore = riskScore;
        this.id = id;
        this.type = type;
        this.amount = amount;
        this.dateTime = dateTime;
        this.riskLevel = riskLevel;
        this.reviewed = reviewed;
        this.explanation = explanation;
        this.indicators = indicators == null ? Collections.emptyList() : List.copyOf(indicators);
        this.modelName = modelName;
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

    public String getExplanation() {
        return explanation;
    }

    public List<String> getIndicators() {
        return indicators;
    }

    public String getModelName() {
        return modelName;
    }

    public BigDecimal getRiskScore() {
        return riskScore;
    }
}
