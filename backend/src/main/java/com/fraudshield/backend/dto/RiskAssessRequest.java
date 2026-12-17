package com.fraudshield.backend.dto;

import com.fraudshield.backend.entity.TransactionType;
import jakarta.validation.constraints.DecimalMin;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotNull;
import java.math.BigDecimal;

/**
 * Provisional feature input payload for {@code POST /api/risk/assess},
 * matching Flutter's {@code RiskInput} model.
 */
public class RiskAssessRequest {

    @NotNull(message = "Transaction type is required")
    private TransactionType type;

    @NotNull(message = "Amount is required")
    @DecimalMin(value = "0.0", inclusive = false, message = "Amount must be greater than 0")
    private BigDecimal amount;

    @NotNull(message = "Hour of day is required")
    @Min(value = 0, message = "Hour of day must be between 0 and 23")
    @Max(value = 23, message = "Hour of day must be between 0 and 23")
    private Integer hourOfDay;

    @NotNull(message = "Sender balance before is required")
    @DecimalMin(value = "0.0", inclusive = true, message = "Sender balance before must be 0 or more")
    private BigDecimal senderBalanceBefore;

    public RiskAssessRequest() {
    }

    public RiskAssessRequest(
            TransactionType type,
            BigDecimal amount,
            Integer hourOfDay,
            BigDecimal senderBalanceBefore
    ) {
        this.type = type;
        this.amount = amount;
        this.hourOfDay = hourOfDay;
        this.senderBalanceBefore = senderBalanceBefore;
    }

    public TransactionType getType() {
        return type;
    }

    public void setType(TransactionType type) {
        this.type = type;
    }

    public BigDecimal getAmount() {
        return amount;
    }

    public void setAmount(BigDecimal amount) {
        this.amount = amount;
    }

    public Integer getHourOfDay() {
        return hourOfDay;
    }

    public void setHourOfDay(Integer hourOfDay) {
        this.hourOfDay = hourOfDay;
    }

    public BigDecimal getSenderBalanceBefore() {
        return senderBalanceBefore;
    }

    public void setSenderBalanceBefore(BigDecimal senderBalanceBefore) {
        this.senderBalanceBefore = senderBalanceBefore;
    }
}
