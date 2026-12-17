package com.fraudshield.backend.service;

import com.fraudshield.backend.dto.RiskAssessRequest;
import com.fraudshield.backend.entity.RiskLevel;
import com.fraudshield.backend.entity.TransactionType;
import java.math.BigDecimal;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.stereotype.Service;

/**
 * Transparent rule-based placeholder risk estimator used until the Python ML microservice is ready.
 * Uses {@code modelName = "demo-stub"} so outputs are never confused with real ML predictions.
 */
@Service
@ConditionalOnProperty(name = "fraudshield.ml.mode", havingValue = "stub")
public class StubRiskPredictionClient implements RiskPredictionClient {

    public static final String MODEL_NAME = "demo-stub";

    private static final BigDecimal HIGH_AMOUNT_THRESHOLD = new BigDecimal("25000.00");
    private static final BigDecimal MEDIUM_AMOUNT_THRESHOLD = new BigDecimal("10000.00");
    private static final BigDecimal MODERATE_RISK_TYPE_AMOUNT = new BigDecimal("5000.00");
    private static final BigDecimal LATE_NIGHT_MEDIUM_AMOUNT = new BigDecimal("2000.00");
    private static final BigDecimal DRAIN_RATIO = new BigDecimal("0.90");

    @Override
    public Map<String, Object> modelInfo() {
        return Map.of(
                "modelName", MODEL_NAME,
                "algorithm", "Rule-based placeholder (no machine learning)"
        );
    }

    @Override
    public RiskPredictionResult predict(RiskAssessRequest input) {
        TransactionType type = input.getType();
        BigDecimal amount = input.getAmount();
        int hour = input.getHourOfDay();
        BigDecimal balanceBefore = input.getSenderBalanceBefore();

        boolean isTransferOrCashOut = type == TransactionType.TRANSFER || type == TransactionType.CASH_OUT;
        boolean isLateNight = hour >= 22 || hour <= 5;
        boolean drainsMostBalance = balanceBefore.compareTo(BigDecimal.ZERO) > 0
                && amount.compareTo(balanceBefore.multiply(DRAIN_RATIO)) >= 0
                && amount.compareTo(MEDIUM_AMOUNT_THRESHOLD) >= 0;

        List<String> indicators = new ArrayList<>();
        if (isTransferOrCashOut) {
            indicators.add("Transaction type '" + type.getValue() + "' carries higher baseline sensitivity in placeholder rules.");
        }
        if (amount.compareTo(HIGH_AMOUNT_THRESHOLD) >= 0) {
            indicators.add("Amount (" + amount + ") meets or exceeds the high placeholder threshold (25000.00).");
        } else if (amount.compareTo(MEDIUM_AMOUNT_THRESHOLD) >= 0) {
            indicators.add("Amount (" + amount + ") meets or exceeds the medium placeholder threshold (10000.00).");
        }
        if (drainsMostBalance) {
            indicators.add("Transaction amount is at least 90% of sender balance before transaction.");
        }
        if (isLateNight) {
            indicators.add("Late-night hour (" + hour + ":00) matched the placeholder time window (22:00-05:59).");
        }

        boolean isHighRisk = (isTransferOrCashOut && amount.compareTo(HIGH_AMOUNT_THRESHOLD) >= 0)
                || drainsMostBalance
                || (isLateNight && amount.compareTo(MEDIUM_AMOUNT_THRESHOLD) >= 0);

        if (isHighRisk) {
            return new RiskPredictionResult(
                    RiskLevel.HIGH,
                    "Evaluated by demo-stub rules as high risk. A high-risk result indicates potentially suspicious activity and does not prove fraud.",
                    indicators,
                    MODEL_NAME
            );
        }

        boolean isMediumRisk = amount.compareTo(MEDIUM_AMOUNT_THRESHOLD) >= 0
                || (isTransferOrCashOut && amount.compareTo(MODERATE_RISK_TYPE_AMOUNT) >= 0)
                || (isLateNight && amount.compareTo(LATE_NIGHT_MEDIUM_AMOUNT) >= 0);

        if (isMediumRisk) {
            return new RiskPredictionResult(
                    RiskLevel.MEDIUM,
                    "Evaluated by demo-stub rules as medium risk. Review the transaction context before treating it as routine.",
                    indicators,
                    MODEL_NAME
            );
        }

        if (indicators.isEmpty()) {
            indicators.add("Amount, transaction type, and hour fall within baseline demo-stub thresholds.");
        }
        return new RiskPredictionResult(
                RiskLevel.LOW,
                "Evaluated by demo-stub rules as low risk. No elevated placeholder rules were triggered.",
                indicators,
                MODEL_NAME
        );
    }
}
