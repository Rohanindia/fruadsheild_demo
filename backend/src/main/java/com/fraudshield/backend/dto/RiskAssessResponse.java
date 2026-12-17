package com.fraudshield.backend.dto;

import com.fraudshield.backend.entity.RiskLevel;
import java.math.BigDecimal;
import java.time.Instant;
import java.util.Collections;
import java.util.List;

/**
 * Response body for {@code POST /api/risk/assess}, returning both the assessment
 * and the persisted {@link TransactionDto}.
 */
public class RiskAssessResponse {

    private final RiskLevel level;
    private final String explanation;
    private final List<String> indicators;
    private final String modelName;
    private final Instant evaluatedAt;
    private final TransactionDto transaction;
    private final BigDecimal riskScore;

    public RiskAssessResponse(
            RiskLevel level,
            String explanation,
            List<String> indicators,
            String modelName,
            Instant evaluatedAt,
            TransactionDto transaction,
            BigDecimal riskScore
    ) {
        this.riskScore = riskScore;
        this.level = level;
        this.explanation = explanation;
        this.indicators = indicators == null ? Collections.emptyList() : List.copyOf(indicators);
        this.modelName = modelName;
        this.evaluatedAt = evaluatedAt;
        this.transaction = transaction;
    }

    public RiskLevel getLevel() {
        return level;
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

    public Instant getEvaluatedAt() {
        return evaluatedAt;
    }

    public TransactionDto getTransaction() {
        return transaction;
    }

    /** Fraud probability (0..1) from the ML model; {@code null} for demo-stub assessments. */
    public BigDecimal getRiskScore() {
        return riskScore;
    }
}
