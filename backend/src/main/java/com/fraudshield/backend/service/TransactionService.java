package com.fraudshield.backend.service;

import com.fraudshield.backend.dto.RiskAssessRequest;
import com.fraudshield.backend.dto.RiskAssessResponse;
import com.fraudshield.backend.dto.TransactionDetailResponse;
import com.fraudshield.backend.dto.TransactionDto;
import com.fraudshield.backend.dto.TransactionListResponse;
import com.fraudshield.backend.entity.RiskLevel;
import com.fraudshield.backend.entity.Transaction;
import com.fraudshield.backend.entity.User;
import com.fraudshield.backend.exception.PredictionServiceUnavailableException;
import com.fraudshield.backend.exception.ResourceNotFoundException;
import com.fraudshield.backend.repository.TransactionRepository;
import com.fraudshield.backend.repository.UserRepository;
import java.math.BigDecimal;
import java.math.RoundingMode;
import java.util.List;
import java.util.Locale;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/**
 * Business logic for transaction risk assessment, retrieval, and review status updates.
 * All reads and writes are scoped by the authenticated user's ID to prevent IDOR access.
 */
@Service
public class TransactionService {

    private static final String TRANSACTION_ID_PREFIX = "TXN-";

    private final TransactionRepository transactionRepository;
    private final UserRepository userRepository;
    private final RiskPredictionClient riskPredictionClient;

    public TransactionService(
            TransactionRepository transactionRepository,
            UserRepository userRepository,
            RiskPredictionClient riskPredictionClient
    ) {
        this.transactionRepository = transactionRepository;
        this.userRepository = userRepository;
        this.riskPredictionClient = riskPredictionClient;
    }

    /**
     * Evaluates risk using {@link RiskPredictionClient}, persists the resulting transaction
     * for {@code userId}, and returns both the assessment and saved transaction atomically.
     */
    @Transactional
    public RiskAssessResponse assessAndSave(Long userId, RiskAssessRequest request) {
        User owner = userRepository.findById(userId)
                .orElseThrow(() -> new ResourceNotFoundException("User account was not found"));

        RiskPredictionResult prediction;
        try {
            prediction = riskPredictionClient.predict(request);
        } catch (PredictionServiceUnavailableException ex) {
            throw ex;
        } catch (RuntimeException ex) {
            throw new PredictionServiceUnavailableException(
                    "Risk prediction service is currently unavailable",
                    ex
            );
        }

        Transaction transaction = new Transaction(
                owner,
                request.getType(),
                request.getAmount(),
                request.getHourOfDay(),
                request.getSenderBalanceBefore(),
                prediction.getLevel(),
                prediction.getExplanation(),
                prediction.getIndicators(),
                prediction.getModelName()
        );

        transaction.setRiskScore(toRiskScore(prediction.getRiskScore()));

        Transaction saved = transactionRepository.save(transaction);
        TransactionDto transactionDto = toTransactionDto(saved);

        return new RiskAssessResponse(
                prediction.getLevel(),
                prediction.getExplanation(),
                prediction.getIndicators(),
                prediction.getModelName(),
                saved.getCreatedAt(),
                transactionDto,
                saved.getRiskScore()
        );
    }

    /**
     * Lists transactions owned by {@code userId}, newest first, optionally filtered by riskLevel or search text.
     */
    @Transactional(readOnly = true)
    public TransactionListResponse listTransactions(Long userId, String riskLevelParam, String search) {
        RiskLevel levelFilter = (riskLevelParam == null || riskLevelParam.isBlank())
                ? null
                : RiskLevel.fromValue(riskLevelParam);

        String searchFilter = (search == null || search.isBlank())
                ? null
                : search.trim().toLowerCase(Locale.ROOT);

        List<TransactionDto> results = transactionRepository
                .findAllByUserIdOrderByCreatedAtDescIdDesc(userId)
                .stream()
                .filter(tx -> levelFilter == null || tx.getRiskLevel() == levelFilter)
                .filter(tx -> matchesSearch(tx, searchFilter))
                .map(this::toTransactionDto)
                .toList();

        return new TransactionListResponse(results);
    }

    /**
     * Loads a single transaction owned by {@code userId}; returns 404 for unknown or unowned IDs.
     */
    @Transactional(readOnly = true)
    public TransactionDetailResponse getTransactionDetail(Long userId, String rawId) {
        Transaction tx = findOwnedTransaction(userId, rawId);
        return new TransactionDetailResponse(
                formatTransactionId(tx.getId()),
                tx.getType(),
                tx.getAmount(),
                tx.getCreatedAt(),
                tx.getRiskLevel(),
                tx.isReviewed(),
                tx.getExplanation(),
                tx.getIndicators(),
                tx.getModelName(),
                tx.getRiskScore()
        );
    }

    /**
     * Updates the reviewed flag on a transaction owned by {@code userId}; returns 404 if unowned.
     */
    @Transactional
    public TransactionDto updateReviewed(Long userId, String rawId, boolean reviewed) {
        Transaction tx = findOwnedTransaction(userId, rawId);
        tx.setReviewed(reviewed);
        Transaction saved = transactionRepository.save(tx);
        return toTransactionDto(saved);
    }

    private Transaction findOwnedTransaction(Long userId, String rawId) {
        Long numericId = parseTransactionId(rawId);
        return transactionRepository.findByIdAndUserId(numericId, userId)
                .orElseThrow(() -> new ResourceNotFoundException("Transaction not found"));
    }

    private Long parseTransactionId(String rawId) {
        if (rawId == null || rawId.isBlank()) {
            throw new ResourceNotFoundException("Transaction not found");
        }
        String trimmed = rawId.trim();
        String numericPart = trimmed.toUpperCase(Locale.ROOT).startsWith(TRANSACTION_ID_PREFIX)
                ? trimmed.substring(TRANSACTION_ID_PREFIX.length())
                : trimmed;
        try {
            long parsed = Long.parseLong(numericPart);
            if (parsed <= 0) {
                throw new ResourceNotFoundException("Transaction not found");
            }
            return parsed;
        } catch (NumberFormatException ex) {
            throw new ResourceNotFoundException("Transaction not found");
        }
    }

    private boolean matchesSearch(Transaction tx, String normalizedSearch) {
        if (normalizedSearch == null) {
            return true;
        }
        String formattedId = formatTransactionId(tx.getId()).toLowerCase(Locale.ROOT);
        String typeValue = tx.getType().getValue().toLowerCase(Locale.ROOT);
        return formattedId.contains(normalizedSearch) || typeValue.contains(normalizedSearch);
    }

    private TransactionDto toTransactionDto(Transaction tx) {
        return new TransactionDto(
                formatTransactionId(tx.getId()),
                tx.getType(),
                tx.getAmount(),
                tx.getCreatedAt(),
                tx.getRiskLevel(),
                tx.isReviewed()
        );
    }

    static BigDecimal toRiskScore(Double probability) {
        if (probability == null || probability.isNaN()) {
            return null;
        }
        double clamped = Math.max(0.0, Math.min(1.0, probability));
        return BigDecimal.valueOf(clamped).setScale(6, RoundingMode.HALF_UP);
    }

    private String formatTransactionId(Long numericId) {
        return TRANSACTION_ID_PREFIX + numericId;
    }
}
