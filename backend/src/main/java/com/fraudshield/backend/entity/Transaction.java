package com.fraudshield.backend.entity;

import jakarta.persistence.Column;
import jakarta.persistence.Convert;
import jakarta.persistence.Entity;
import jakarta.persistence.FetchType;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.JoinColumn;
import jakarta.persistence.ManyToOne;
import jakarta.persistence.PrePersist;
import jakarta.persistence.Table;
import java.math.BigDecimal;
import java.time.Instant;
import java.util.Collections;
import java.util.List;

/**
 * JPA entity representing one assessed transaction stored in {@code transactions}.
 */
@Entity
@Table(name = "transactions")
public class Transaction {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "user_id", nullable = false)
    private User user;

    @Column(name = "type", nullable = false, length = 20)
    private TransactionType type;

    @Column(name = "amount", nullable = false, precision = 18, scale = 2)
    private BigDecimal amount;

    @Column(name = "hour_of_day", nullable = false)
    private Integer hourOfDay;

    @Column(name = "sender_balance_before", nullable = false, precision = 18, scale = 2)
    private BigDecimal senderBalanceBefore;

    @Column(name = "risk_level", nullable = false, length = 10)
    private RiskLevel riskLevel;

    @Column(name = "explanation", columnDefinition = "TEXT")
    private String explanation;

    @Convert(converter = StringListJsonConverter.class)
    @Column(name = "indicators", columnDefinition = "TEXT")
    private List<String> indicators;

    @Column(name = "model_name", nullable = false, length = 80)
    private String modelName;

    @Column(name = "reviewed", nullable = false)
    private boolean reviewed;

    /** Fraud probability (0..1) from the ML service; null for demo-stub assessments. */
    @Column(name = "risk_score", precision = 9, scale = 6)
    private BigDecimal riskScore;

    @Column(name = "created_at", nullable = false, updatable = false)
    private Instant createdAt;

    public Transaction() {
    }

    public Transaction(
            User user,
            TransactionType type,
            BigDecimal amount,
            Integer hourOfDay,
            BigDecimal senderBalanceBefore,
            RiskLevel riskLevel,
            String explanation,
            List<String> indicators,
            String modelName
    ) {
        this.user = user;
        this.type = type;
        this.amount = amount;
        this.hourOfDay = hourOfDay;
        this.senderBalanceBefore = senderBalanceBefore;
        this.riskLevel = riskLevel;
        this.explanation = explanation;
        this.indicators = indicators == null ? Collections.emptyList() : List.copyOf(indicators);
        this.modelName = modelName;
        this.reviewed = false;
    }

    @PrePersist
    protected void onCreate() {
        if (this.createdAt == null) {
            this.createdAt = Instant.now();
        }
    }

    public Long getId() {
        return id;
    }

    public void setId(Long id) {
        this.id = id;
    }

    public User getUser() {
        return user;
    }

    public void setUser(User user) {
        this.user = user;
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

    public RiskLevel getRiskLevel() {
        return riskLevel;
    }

    public void setRiskLevel(RiskLevel riskLevel) {
        this.riskLevel = riskLevel;
    }

    public String getExplanation() {
        return explanation;
    }

    public void setExplanation(String explanation) {
        this.explanation = explanation;
    }

    public List<String> getIndicators() {
        return indicators;
    }

    public void setIndicators(List<String> indicators) {
        this.indicators = indicators == null ? Collections.emptyList() : List.copyOf(indicators);
    }

    public String getModelName() {
        return modelName;
    }

    public void setModelName(String modelName) {
        this.modelName = modelName;
    }

    public boolean isReviewed() {
        return reviewed;
    }

    public void setReviewed(boolean reviewed) {
        this.reviewed = reviewed;
    }

    public Instant getCreatedAt() {
        return createdAt;
    }

    public void setCreatedAt(Instant createdAt) {
        this.createdAt = createdAt;
    }

    public BigDecimal getRiskScore() {
        return riskScore;
    }

    public void setRiskScore(BigDecimal riskScore) {
        this.riskScore = riskScore;
    }
}
