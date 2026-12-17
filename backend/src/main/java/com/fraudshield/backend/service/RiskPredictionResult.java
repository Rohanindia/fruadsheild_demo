package com.fraudshield.backend.service;

import com.fraudshield.backend.entity.RiskLevel;
import java.util.Collections;
import java.util.List;

/**
 * Internal value object returned by {@link RiskPredictionClient}.
 */
public class RiskPredictionResult {

    private final RiskLevel level;
    private final String explanation;
    private final List<String> indicators;
    private final String modelName;
    private final Double riskScore;

    public RiskPredictionResult(
            RiskLevel level,
            String explanation,
            List<String> indicators,
            String modelName
    ) {
        this(level, explanation, indicators, modelName, null);
    }

    /**
     * @param riskScore fraud probability between 0 and 1 from the ML model, or {@code null} if unavailable
     */
    public RiskPredictionResult(
            RiskLevel level,
            String explanation,
            List<String> indicators,
            String modelName,
            Double riskScore
    ) {
        this.riskScore = riskScore;
        this.level = level;
        this.explanation = explanation;
        this.indicators = indicators == null ? Collections.emptyList() : List.copyOf(indicators);
        this.modelName = modelName;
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

    public Double getRiskScore() {
        return riskScore;
    }
}
