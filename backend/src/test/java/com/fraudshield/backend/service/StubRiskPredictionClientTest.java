package com.fraudshield.backend.service;

import static org.assertj.core.api.Assertions.assertThat;

import com.fraudshield.backend.dto.RiskAssessRequest;
import com.fraudshield.backend.entity.RiskLevel;
import com.fraudshield.backend.entity.TransactionType;
import java.math.BigDecimal;
import org.junit.jupiter.api.Test;

class StubRiskPredictionClientTest {

    private final StubRiskPredictionClient client = new StubRiskPredictionClient();

    @Test
    void assignsHighRiskForLargeTransferAndExposesDemoStubModelName() {
        RiskAssessRequest input = new RiskAssessRequest(
                TransactionType.TRANSFER,
                new BigDecimal("35000.00"),
                14,
                new BigDecimal("100000.00")
        );

        RiskPredictionResult result = client.predict(input);

        assertThat(result.getLevel()).isEqualTo(RiskLevel.HIGH);
        assertThat(result.getModelName()).isEqualTo("demo-stub");
        assertThat(result.getExplanation()).contains("does not prove fraud");
        assertThat(result.getIndicators()).isNotEmpty();
    }

    @Test
    void assignsHighRiskForNearBalanceDrainOverMediumThreshold() {
        RiskAssessRequest input = new RiskAssessRequest(
                TransactionType.PAYMENT,
                new BigDecimal("14000.00"),
                11,
                new BigDecimal("15000.00")
        );

        RiskPredictionResult result = client.predict(input);

        assertThat(result.getLevel()).isEqualTo(RiskLevel.HIGH);
        assertThat(result.getModelName()).isEqualTo("demo-stub");
        assertThat(result.getIndicators()).anyMatch(item -> item.contains("90%"));
    }

    @Test
    void assignsMediumRiskForModerateCashOut() {
        RiskAssessRequest input = new RiskAssessRequest(
                TransactionType.CASH_OUT,
                new BigDecimal("6000.00"),
                12,
                new BigDecimal("50000.00")
        );

        RiskPredictionResult result = client.predict(input);

        assertThat(result.getLevel()).isEqualTo(RiskLevel.MEDIUM);
        assertThat(result.getModelName()).isEqualTo("demo-stub");
    }

    @Test
    void assignsLowRiskForRoutineDaytimePayment() {
        RiskAssessRequest input = new RiskAssessRequest(
                TransactionType.PAYMENT,
                new BigDecimal("450.00"),
                14,
                new BigDecimal("12000.00")
        );

        RiskPredictionResult result = client.predict(input);

        assertThat(result.getLevel()).isEqualTo(RiskLevel.LOW);
        assertThat(result.getModelName()).isEqualTo("demo-stub");
        assertThat(result.getIndicators()).hasSize(1);
    }
}
