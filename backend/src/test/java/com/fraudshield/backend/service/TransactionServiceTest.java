package com.fraudshield.backend.service;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

import com.fraudshield.backend.dto.RiskAssessRequest;
import com.fraudshield.backend.dto.RiskAssessResponse;
import com.fraudshield.backend.dto.TransactionDto;
import com.fraudshield.backend.dto.TransactionListResponse;
import com.fraudshield.backend.entity.RiskLevel;
import com.fraudshield.backend.entity.Transaction;
import com.fraudshield.backend.entity.TransactionType;
import com.fraudshield.backend.entity.User;
import com.fraudshield.backend.exception.PredictionServiceUnavailableException;
import com.fraudshield.backend.exception.ResourceNotFoundException;
import com.fraudshield.backend.repository.TransactionRepository;
import com.fraudshield.backend.repository.UserRepository;
import java.math.BigDecimal;
import java.time.Instant;
import java.util.List;
import java.util.Optional;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

@ExtendWith(MockitoExtension.class)
class TransactionServiceTest {

    @Mock
    private TransactionRepository transactionRepository;

    @Mock
    private UserRepository userRepository;

    @Mock
    private RiskPredictionClient riskPredictionClient;

    private TransactionService transactionService;

    @BeforeEach
    void setUp() {
        transactionService = new TransactionService(
                transactionRepository,
                userRepository,
                riskPredictionClient
        );
    }

    @Test
    void assessAndSavePersistsTransactionAndReturnsAssessment() {
        User user = new User("Aarav Sharma", "aarav@example.com", "+91 9876543210", "hash");
        user.setId(7L);

        RiskAssessRequest request = new RiskAssessRequest(
                TransactionType.TRANSFER,
                new BigDecimal("35000.00"),
                23,
                new BigDecimal("40000.00")
        );

        RiskPredictionResult prediction = new RiskPredictionResult(
                RiskLevel.HIGH,
                "Demo stub high risk explanation.",
                List.of("High amount", "Late hour"),
                "demo-stub"
        );

        when(userRepository.findById(7L)).thenReturn(Optional.of(user));
        when(riskPredictionClient.predict(request)).thenReturn(prediction);
        when(transactionRepository.save(any(Transaction.class))).thenAnswer(invocation -> {
            Transaction saved = invocation.getArgument(0);
            saved.setId(101L);
            saved.setCreatedAt(Instant.parse("2026-12-13T04:00:00Z"));
            return saved;
        });

        RiskAssessResponse response = transactionService.assessAndSave(7L, request);

        assertThat(response.getLevel()).isEqualTo(RiskLevel.HIGH);
        assertThat(response.getModelName()).isEqualTo("demo-stub");
        assertThat(response.getEvaluatedAt()).isEqualTo(Instant.parse("2026-12-13T04:00:00Z"));
        assertThat(response.getTransaction().getId()).isEqualTo("TXN-101");
        assertThat(response.getTransaction().getType()).isEqualTo(TransactionType.TRANSFER);
        assertThat(response.getTransaction().getAmount()).isEqualByComparingTo("35000.00");
        assertThat(response.getTransaction().isReviewed()).isFalse();
    }

    @Test
    void assessAndSaveThrows503ExceptionAndDoesNotSaveWhenClientFails() {
        User user = new User("Aarav Sharma", "aarav@example.com", "+91 9876543210", "hash");
        user.setId(7L);

        RiskAssessRequest request = new RiskAssessRequest(
                TransactionType.PAYMENT,
                new BigDecimal("500.00"),
                12,
                new BigDecimal("5000.00")
        );

        when(userRepository.findById(7L)).thenReturn(Optional.of(user));
        when(riskPredictionClient.predict(request)).thenThrow(new RuntimeException("ML downstream error"));

        assertThatThrownBy(() -> transactionService.assessAndSave(7L, request))
                .isInstanceOf(PredictionServiceUnavailableException.class)
                .hasMessage("Risk prediction service is currently unavailable");

        verify(transactionRepository, never()).save(any());
    }

    @Test
    void listTransactionsFiltersByRiskLevelAndSearchText() {
        User user = new User("Aarav Sharma", "aarav@example.com", "+91 9876543210", "hash");
        user.setId(7L);

        Transaction highTx = new Transaction(
                user, TransactionType.TRANSFER, new BigDecimal("30000.00"), 23,
                new BigDecimal("50000.00"), RiskLevel.HIGH, "exp", List.of("ind"), "demo-stub"
        );
        highTx.setId(202L);
        highTx.setCreatedAt(Instant.parse("2026-12-13T05:00:00Z"));

        Transaction lowTx = new Transaction(
                user, TransactionType.PAYMENT, new BigDecimal("250.00"), 14,
                new BigDecimal("5000.00"), RiskLevel.LOW, "exp", List.of("ind"), "demo-stub"
        );
        lowTx.setId(201L);
        lowTx.setCreatedAt(Instant.parse("2026-12-13T04:00:00Z"));

        when(transactionRepository.findAllByUserIdOrderByCreatedAtDescIdDesc(7L))
                .thenReturn(List.of(highTx, lowTx));

        TransactionListResponse filtered = transactionService.listTransactions(7L, "high", "transfer");
        assertThat(filtered.getTransactions()).hasSize(1);
        assertThat(filtered.getTransactions().get(0).getId()).isEqualTo("TXN-202");
    }

    @Test
    void getDetailThrows404WhenTransactionBelongsToAnotherUser() {
        when(transactionRepository.findByIdAndUserId(99L, 7L)).thenReturn(Optional.empty());

        assertThatThrownBy(() -> transactionService.getTransactionDetail(7L, "TXN-99"))
                .isInstanceOf(ResourceNotFoundException.class)
                .hasMessage("Transaction not found");
    }

    @Test
    void updateReviewedUpdatesOwnedTransactionFlag() {
        User user = new User("Aarav Sharma", "aarav@example.com", "+91 9876543210", "hash");
        user.setId(7L);

        Transaction tx = new Transaction(
                user, TransactionType.CASH_OUT, new BigDecimal("8000.00"), 18,
                new BigDecimal("20000.00"), RiskLevel.MEDIUM, "exp", List.of("ind"), "demo-stub"
        );
        tx.setId(55L);
        tx.setCreatedAt(Instant.parse("2026-12-13T05:00:00Z"));

        when(transactionRepository.findByIdAndUserId(55L, 7L)).thenReturn(Optional.of(tx));
        when(transactionRepository.save(tx)).thenReturn(tx);

        TransactionDto updated = transactionService.updateReviewed(7L, "TXN-55", true);

        assertThat(updated.isReviewed()).isTrue();
        assertThat(updated.getId()).isEqualTo("TXN-55");
    }
}
