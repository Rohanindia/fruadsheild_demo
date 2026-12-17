package com.fraudshield.backend.dto.admin;

import com.fraudshield.backend.entity.RiskLevel;
import com.fraudshield.backend.entity.TransactionType;
import java.math.BigDecimal;
import java.time.Instant;
import java.time.LocalDate;
import java.util.List;
import java.util.Map;

/**
 * Response bodies for the {@code /api/admin/**} endpoints (ADMIN role only).
 */
public final class AdminDtos {

    private AdminDtos() {
    }

    /** {@code GET /api/admin/stats}. */
    public record AdminStatsResponse(
            long totalUsers,
            long totalTransactions,
            long lowRisk,
            long mediumRisk,
            long highRisk,
            long unreviewedHighRisk,
            double highRiskRate,
            Map<String, Long> byType,
            List<DailyCount> last7Days,
            Instant generatedAt
    ) {
    }

    /** Transactions assessed on one UTC day. */
    public record DailyCount(LocalDate date, long total, long highRisk) {
    }

    /** One transaction with its owner, for the admin review queue. */
    public record AdminTransactionDto(
            String id,
            TransactionType type,
            BigDecimal amount,
            Instant dateTime,
            RiskLevel riskLevel,
            boolean reviewed,
            BigDecimal riskScore,
            String modelName,
            String userId,
            String userName,
            String userEmail
    ) {
    }

    /** {@code GET /api/admin/transactions}. */
    public record AdminTransactionListResponse(List<AdminTransactionDto> transactions) {
    }

    /** One account in {@code GET /api/admin/users}. */
    public record AdminUserDto(
            String id,
            String fullName,
            String email,
            String role,
            Instant createdAt,
            long transactionCount,
            long highRiskCount
    ) {
    }

    /** {@code GET /api/admin/users}. */
    public record AdminUserListResponse(List<AdminUserDto> users) {
    }
}
