package com.fraudshield.backend.repository;

import com.fraudshield.backend.entity.RiskLevel;
import com.fraudshield.backend.entity.Transaction;
import java.time.Instant;
import java.util.List;
import java.util.Optional;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

/**
 * Spring Data JPA repository for {@link Transaction}.
 * All user-facing lookups scope by {@code userId} to prevent cross-user IDOR access.
 */
public interface TransactionRepository extends JpaRepository<Transaction, Long> {

    List<Transaction> findAllByUserIdOrderByCreatedAtDescIdDesc(Long userId);

    Optional<Transaction> findByIdAndUserId(Long id, Long userId);

    // ---- Admin module (all users) ----

    List<Transaction> findAllByOrderByCreatedAtDescIdDesc();

    List<Transaction> findAllByCreatedAtGreaterThanEqual(Instant from);

    long countByUserId(Long userId);

    /** Rows of [RiskLevel, Long count]. */
    @Query("select t.riskLevel, count(t) from Transaction t group by t.riskLevel")
    List<Object[]> countGroupedByRiskLevel();

    /** Rows of [TransactionType, Long count]. */
    @Query("select t.type, count(t) from Transaction t group by t.type")
    List<Object[]> countGroupedByType();

    /** Rows of [Long userId, Long total, Long highRisk]. */
    @Query("select t.user.id, count(t), sum(case when t.riskLevel = :level then 1 else 0 end) "
            + "from Transaction t group by t.user.id")
    List<Object[]> countGroupedByUser(@Param("level") RiskLevel level);

    long countByRiskLevelAndReviewedFalse(RiskLevel riskLevel);
}
