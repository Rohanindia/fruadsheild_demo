package com.fraudshield.backend.service;

import com.fraudshield.backend.dto.RiskAssessRequest;
import java.util.Map;

/**
 * Abstraction for predicting transaction risk.
 * Allows swapping the rule-based stub for the Python ML HTTP client without changing controllers or services.
 */
public interface RiskPredictionClient {

    RiskPredictionResult predict(RiskAssessRequest input);

    /**
     * Describes the model behind this client (name, thresholds, test metrics) for the admin module.
     */
    default Map<String, Object> modelInfo() {
        return Map.of("modelName", "unknown");
    }
}
