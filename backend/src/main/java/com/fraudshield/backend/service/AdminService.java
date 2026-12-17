package com.fraudshield.backend.service;

import com.fraudshield.backend.dto.admin.AdminDtos.AdminStatsResponse;
import com.fraudshield.backend.dto.admin.AdminDtos.AdminTransactionDto;
import com.fraudshield.backend.dto.admin.AdminDtos.AdminTransactionListResponse;
import com.fraudshield.backend.dto.admin.AdminDtos.AdminUserDto;
import com.fraudshield.backend.dto.admin.AdminDtos.AdminUserListResponse;
import com.fraudshield.backend.dto.admin.AdminDtos.DailyCount;
import com.fraudshield.backend.entity.RiskLevel;
import com.fraudshield.backend.entity.Transaction;
import com.fraudshield.backend.entity.TransactionType;
import com.fraudshield.backend.entity.User;
import com.fraudshield.backend.exception.ResourceNotFoundException;
import com.fraudshield.backend.repository.TransactionRepository;
import com.fraudshield.backend.repository.UserRepository;
import java.time.Clock;
import java.time.Instant;
import java.time.LocalDate;
import java.time.ZoneOffset;
import java.util.ArrayList;
import java.util.EnumMap;
import java.util.HashMap;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/**
 * Read-mostly views across ALL users for the administrator role.
 * Access is restricted to {@code ROLE_ADMIN} in {@code SecurityConfig}.
 */
@Service
public class AdminService {

    private static final int MAX_TRANSACTIONS = 500;
    private static final int DAYS_IN_TREND = 7;

    private final TransactionRepository transactionRepository;
    private final UserRepository userRepository;
    private final RiskPredictionClient riskPredictionClient;
    private final Clock clock;

    @Autowired
    public AdminService(
            TransactionRepository transactionRepository,
            UserRepository userRepository,
            RiskPredictionClient riskPredictionClient
    ) {
        this(transactionRepository, userRepository, riskPredictionClient, Clock.systemUTC());
    }

    AdminService(
            TransactionRepository transactionRepository,
            UserRepository userRepository,
            RiskPredictionClient riskPredictionClient,
            Clock clock
    ) {
        this.transactionRepository = transactionRepository;
        this.userRepository = userRepository;
        this.riskPredictionClient = riskPredictionClient;
        this.clock = clock;
    }

    @Transactional(readOnly = true)
    public AdminStatsResponse stats() {
        Map<RiskLevel, Long> byLevel = new EnumMap<>(RiskLevel.class);
        for (RiskLevel level : RiskLevel.values()) {
            byLevel.put(level, 0L);
        }
        for (Object[] row : transactionRepository.countGroupedByRiskLevel()) {
            byLevel.put((RiskLevel) row[0], ((Number) row[1]).longValue());
        }
        long total = byLevel.values().stream().mapToLong(Long::longValue).sum();

        Map<String, Long> byType = new LinkedHashMap<>();
        for (TransactionType type : TransactionType.values()) {
            byType.put(type.getValue(), 0L);
        }
        for (Object[] row : transactionRepository.countGroupedByType()) {
            byType.put(((TransactionType) row[0]).getValue(), ((Number) row[1]).longValue());
        }

        long high = byLevel.get(RiskLevel.HIGH);
        return new AdminStatsResponse(
                userRepository.count(),
                total,
                byLevel.get(RiskLevel.LOW),
                byLevel.get(RiskLevel.MEDIUM),
                high,
                transactionRepository.countByRiskLevelAndReviewedFalse(RiskLevel.HIGH),
                total == 0 ? 0.0 : (double) high / total,
                byType,
                lastDays(),
                clock.instant()
        );
    }

    private List<DailyCount> lastDays() {
        LocalDate today = LocalDate.now(clock.withZone(ZoneOffset.UTC));
        LocalDate first = today.minusDays(DAYS_IN_TREND - 1L);
        Instant from = first.atStartOfDay(ZoneOffset.UTC).toInstant();

        Map<LocalDate, long[]> counts = new LinkedHashMap<>();
        for (int i = 0; i < DAYS_IN_TREND; i++) {
            counts.put(first.plusDays(i), new long[2]);
        }
        for (Transaction tx : transactionRepository.findAllByCreatedAtGreaterThanEqual(from)) {
            long[] c = counts.get(LocalDate.ofInstant(tx.getCreatedAt(), ZoneOffset.UTC));
            if (c != null) {
                c[0]++;
                if (tx.getRiskLevel() == RiskLevel.HIGH) {
                    c[1]++;
                }
            }
        }
        List<DailyCount> out = new ArrayList<>();
        counts.forEach((date, c) -> out.add(new DailyCount(date, c[0], c[1])));
        return out;
    }

    /**
     * All users' transactions, newest first, optionally filtered. Capped at 500 rows.
     */
    @Transactional(readOnly = true)
    public AdminTransactionListResponse transactions(String riskLevelParam, Boolean reviewed, String search) {
        RiskLevel level = (riskLevelParam == null || riskLevelParam.isBlank())
                ? null
                : RiskLevel.fromValue(riskLevelParam);
        String needle = (search == null || search.isBlank()) ? null : search.trim().toLowerCase(Locale.ROOT);

        List<AdminTransactionDto> rows = transactionRepository.findAllByOrderByCreatedAtDescIdDesc().stream()
                .filter(tx -> level == null || tx.getRiskLevel() == level)
                .filter(tx -> reviewed == null || tx.isReviewed() == reviewed)
                .map(this::toDto)
                .filter(dto -> needle == null || matches(dto, needle))
                .limit(MAX_TRANSACTIONS)
                .toList();
        return new AdminTransactionListResponse(rows);
    }

    @Transactional
    public AdminTransactionDto setReviewed(String rawId, boolean reviewed) {
        Transaction tx = transactionRepository.findById(parseId(rawId, "TXN-"))
                .orElseThrow(() -> new ResourceNotFoundException("Transaction not found"));
        tx.setReviewed(reviewed);
        return toDto(transactionRepository.save(tx));
    }

    @Transactional(readOnly = true)
    public AdminUserListResponse users() {
        Map<Long, long[]> counts = new HashMap<>();
        for (Object[] row : transactionRepository.countGroupedByUser(RiskLevel.HIGH)) {
            long totalForUser = ((Number) row[1]).longValue();
            long highForUser = row[2] == null ? 0L : ((Number) row[2]).longValue();
            counts.put(((Number) row[0]).longValue(), new long[] {totalForUser, highForUser});
        }
        List<AdminUserDto> users = userRepository.findAllByOrderByCreatedAtDesc().stream()
                .map(u -> {
                    long[] c = counts.getOrDefault(u.getId(), new long[2]);
                    return new AdminUserDto("USR-" + u.getId(), u.getFullName(), u.getEmail(),
                            u.getRole(), u.getCreatedAt(), c[0], c[1]);
                })
                .toList();
        return new AdminUserListResponse(users);
    }

    public Map<String, Object> modelInfo() {
        return riskPredictionClient.modelInfo();
    }

    private AdminTransactionDto toDto(Transaction tx) {
        User owner = tx.getUser();
        return new AdminTransactionDto(
                "TXN-" + tx.getId(),
                tx.getType(),
                tx.getAmount(),
                tx.getCreatedAt(),
                tx.getRiskLevel(),
                tx.isReviewed(),
                tx.getRiskScore(),
                tx.getModelName(),
                "USR-" + owner.getId(),
                owner.getFullName(),
                owner.getEmail()
        );
    }

    private static boolean matches(AdminTransactionDto dto, String needle) {
        return dto.id().toLowerCase(Locale.ROOT).contains(needle)
                || dto.type().getValue().toLowerCase(Locale.ROOT).contains(needle)
                || dto.userName().toLowerCase(Locale.ROOT).contains(needle)
                || dto.userEmail().toLowerCase(Locale.ROOT).contains(needle);
    }

    private static Long parseId(String rawId, String prefix) {
        if (rawId == null || rawId.isBlank()) {
            throw new ResourceNotFoundException("Transaction not found");
        }
        String trimmed = rawId.trim();
        String digits = trimmed.toUpperCase(Locale.ROOT).startsWith(prefix)
                ? trimmed.substring(prefix.length())
                : trimmed;
        try {
            long id = Long.parseLong(digits);
            if (id <= 0) {
                throw new ResourceNotFoundException("Transaction not found");
            }
            return id;
        } catch (NumberFormatException ex) {
            throw new ResourceNotFoundException("Transaction not found");
        }
    }
}
