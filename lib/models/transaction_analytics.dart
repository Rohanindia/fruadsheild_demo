import '../utils/formatters.dart';
import 'transaction.dart';

/// Pure Dart summary metrics derived from a list of [Transaction] records.
///
/// Keeping calculations in a plain Dart class makes the math easy to unit-test
/// without pumping any Flutter widgets.
class TransactionAnalytics {
  const TransactionAnalytics({
    required this.total,
    required this.countByRisk,
    required this.reviewedCount,
    required this.reviewedPercentage,
    required this.countByType,
    required this.totalAmountByType,
  });

  /// Computes analytics metrics from [transactions] using `where`, `fold`, and maps.
  factory TransactionAnalytics.from(List<Transaction> transactions) {
    final int total = transactions.length;
    final int reviewedCount = transactions
        .where((Transaction tx) => tx.reviewed)
        .length;
    final double reviewedPercentage =
        total == 0 ? 0.0 : (reviewedCount / total) * 100.0;

    final Map<RiskLevel, int> riskCounts = transactions.fold<Map<RiskLevel, int>>(
      {for (final RiskLevel level in RiskLevel.values) level: 0},
      (Map<RiskLevel, int> acc, Transaction tx) {
        acc[tx.riskLevel] = (acc[tx.riskLevel] ?? 0) + 1;
        return acc;
      },
    );

    final Map<TransactionType, int> typeCounts =
        transactions.fold<Map<TransactionType, int>>(
          {for (final TransactionType type in TransactionType.values) type: 0},
          (Map<TransactionType, int> acc, Transaction tx) {
            acc[tx.type] = (acc[tx.type] ?? 0) + 1;
            return acc;
          },
        );

    final Map<TransactionType, double> typeAmounts =
        transactions.fold<Map<TransactionType, double>>(
          {for (final TransactionType type in TransactionType.values) type: 0.0},
          (Map<TransactionType, double> acc, Transaction tx) {
            acc[tx.type] = (acc[tx.type] ?? 0.0) + tx.amount;
            return acc;
          },
        );

    return TransactionAnalytics(
      total: total,
      countByRisk: Map<RiskLevel, int>.unmodifiable(riskCounts),
      reviewedCount: reviewedCount,
      reviewedPercentage: reviewedPercentage,
      countByType: Map<TransactionType, int>.unmodifiable(typeCounts),
      totalAmountByType: Map<TransactionType, double>.unmodifiable(typeAmounts),
    );
  }

  final int total;
  final Map<RiskLevel, int> countByRisk;
  final int reviewedCount;
  final double reviewedPercentage;
  final Map<TransactionType, int> countByType;
  final Map<TransactionType, double> totalAmountByType;

  int get lowRiskCount => countByRisk[RiskLevel.low] ?? 0;
  int get mediumRiskCount => countByRisk[RiskLevel.medium] ?? 0;
  int get highRiskCount => countByRisk[RiskLevel.high] ?? 0;
  int get reviewedPercentRounded => reviewedPercentage.round();

  /// Returns plain-text summary lines suitable for display and clipboard copy.
  List<String> get summaryLines {
    return [
      'Total analysed (sample data): $total',
      'Risk breakdown: High $highRiskCount, Medium $mediumRiskCount, Low $lowRiskCount',
      'Reviewed: $reviewedCount of $total ($reviewedPercentRounded%)',
      for (final TransactionType type in TransactionType.values)
        '${type.label}: ${countByType[type] ?? 0} txns (${formatAmount(totalAmountByType[type] ?? 0)})',
    ];
  }

  String toPlainTextReport() {
    return [
      'FraudShield Analytics Summary (Sample data)',
      ...summaryLines,
    ].join('\n');
  }
}
