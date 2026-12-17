package com.fraudshield.backend.service;

import com.fasterxml.jackson.annotation.JsonIgnoreProperties;
import com.fraudshield.backend.dto.RiskAssessRequest;
import com.fraudshield.backend.entity.RiskLevel;
import com.fraudshield.backend.exception.PredictionServiceUnavailableException;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.core.ParameterizedTypeReference;
import org.springframework.http.MediaType;
import org.springframework.http.client.SimpleClientHttpRequestFactory;
import org.springframework.stereotype.Service;
import org.springframework.web.client.RestClient;
import org.springframework.web.client.RestClientException;

/**
 * Calls the Python ML service ({@code ml-service/app.py}) over HTTP.
 * Active unless {@code fraudshield.ml.mode=stub}. Any network error, timeout, non-2xx answer or
 * malformed body becomes {@link PredictionServiceUnavailableException}, which the API returns as 503.
 */
@Service
@ConditionalOnProperty(name = "fraudshield.ml.mode", havingValue = "http", matchIfMissing = true)
public class HttpRiskPredictionClient implements RiskPredictionClient {

    private static final String UNAVAILABLE = "Risk prediction service is currently unavailable";

    private final RestClient restClient;

    @Autowired
    public HttpRiskPredictionClient(
            @Value("${fraudshield.ml.base-url:http://localhost:8000}") String baseUrl,
            @Value("${fraudshield.ml.connect-timeout-ms:2000}") int connectTimeoutMs,
            @Value("${fraudshield.ml.read-timeout-ms:5000}") int readTimeoutMs
    ) {
        SimpleClientHttpRequestFactory requestFactory = new SimpleClientHttpRequestFactory();
        requestFactory.setConnectTimeout(connectTimeoutMs);
        requestFactory.setReadTimeout(readTimeoutMs);
        this.restClient = RestClient.builder()
                .baseUrl(baseUrl)
                .requestFactory(requestFactory)
                .build();
    }

    @Override
    public RiskPredictionResult predict(RiskAssessRequest input) {
        Map<String, Object> body = new LinkedHashMap<>();
        body.put("type", input.getType().getValue());
        body.put("amount", input.getAmount());
        body.put("hourOfDay", input.getHourOfDay());
        body.put("senderBalanceBefore", input.getSenderBalanceBefore());

        MlPredictResponse response;
        try {
            response = restClient.post()
                    .uri("/predict")
                    .contentType(MediaType.APPLICATION_JSON)
                    .accept(MediaType.APPLICATION_JSON)
                    .body(body)
                    .retrieve()
                    .body(MlPredictResponse.class);
        } catch (RestClientException ex) {
            throw new PredictionServiceUnavailableException(UNAVAILABLE, ex);
        }

        if (response == null || response.level() == null || response.modelName() == null) {
            throw new PredictionServiceUnavailableException(
                    "Risk prediction service returned an incomplete response", null);
        }

        RiskLevel level;
        try {
            level = RiskLevel.fromValue(response.level());
        } catch (IllegalArgumentException ex) {
            throw new PredictionServiceUnavailableException(
                    "Risk prediction service returned an unknown risk level", ex);
        }

        return new RiskPredictionResult(
                level,
                response.explanation(),
                response.indicators(),
                response.modelName(),
                response.probability()
        );
    }

    @Override
    public Map<String, Object> modelInfo() {
        try {
            Map<String, Object> info = restClient.get()
                    .uri("/model/info")
                    .accept(MediaType.APPLICATION_JSON)
                    .retrieve()
                    .body(new ParameterizedTypeReference<Map<String, Object>>() { });
            if (info == null) {
                throw new PredictionServiceUnavailableException(UNAVAILABLE, null);
            }
            return info;
        } catch (RestClientException ex) {
            throw new PredictionServiceUnavailableException(UNAVAILABLE, ex);
        }
    }

    /** Body of {@code POST /predict} from the Python service. Extra fields (e.g. latencyMs) are ignored. */
    @JsonIgnoreProperties(ignoreUnknown = true)
    public record MlPredictResponse(
            String level,
            Double probability,
            String explanation,
            List<String> indicators,
            String modelName
    ) {
    }
}
