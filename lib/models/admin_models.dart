import 'transaction.dart';

/// Transactions assessed on one day, for the admin trend chart.
class DailyCount {
  const DailyCount({
    required this.date,
    required this.total,
    required this.highRisk,
  });

  final DateTime date;
  final int total;
  final int highRisk;
}

/// `GET /api/admin/stats`: system-wide statistics across all users.
class AdminStats {
  const AdminStats({
    required this.totalUsers,
    required this.totalTransactions,
    required this.lowRisk,
    required this.mediumRisk,
    required this.highRisk,
    required this.unreviewedHighRisk,
    required this.highRiskRate,
    required this.byType,
    required this.last7Days,
  });

  final int totalUsers;
  final int totalTransactions;
  final int lowRisk;
  final int mediumRisk;
  final int highRisk;
  final int unreviewedHighRisk;

  /// Share of all assessed transactions rated high risk (0 to 1).
  final double highRiskRate;
  final Map<TransactionType, int> byType;
  final List<DailyCount> last7Days;
}

/// One transaction with its owner, in the admin review queue.
class AdminTransaction {
  const AdminTransaction({
    required this.transaction,
    required this.userId,
    required this.userName,
    required this.userEmail,
  });

  final Transaction transaction;
  final String userId;
  final String userName;
  final String userEmail;

  AdminTransaction copyWith({Transaction? transaction}) {
    return AdminTransaction(
      transaction: transaction ?? this.transaction,
      userId: userId,
      userName: userName,
      userEmail: userEmail,
    );
  }
}

/// One account in `GET /api/admin/users`.
class AdminUser {
  const AdminUser({
    required this.id,
    required this.fullName,
    required this.email,
    required this.role,
    required this.createdAt,
    required this.transactionCount,
    required this.highRiskCount,
  });

  final String id;
  final String fullName;
  final String email;
  final String role;
  final DateTime? createdAt;
  final int transactionCount;
  final int highRiskCount;

  bool get isAdmin => role == 'ADMIN';
}

/// Precision, recall and confusion counts measured on the held-out test set.
class ModelTestMetrics {
  const ModelTestMetrics({
    required this.precision,
    required this.recall,
    required this.f1,
    required this.falsePositiveRate,
    required this.truePositives,
    required this.falsePositives,
    required this.falseNegatives,
    required this.trueNegatives,
  });

  final double precision;
  final double recall;
  final double f1;
  final double falsePositiveRate;
  final int truePositives;
  final int falsePositives;
  final int falseNegatives;
  final int trueNegatives;
}

/// `GET /api/admin/model`: which model is live and how it scored when tested.
class ModelInfo {
  const ModelInfo({
    required this.modelName,
    this.algorithm,
    this.trainedAt,
    this.testRows,
    this.testFraudRows,
    this.highThreshold,
    this.mediumThreshold,
    this.rocAuc,
    this.prAuc,
    this.metrics,
  });

  final String modelName;
  final String? algorithm;
  final String? trainedAt;
  final int? testRows;
  final int? testFraudRows;
  final double? highThreshold;
  final double? mediumThreshold;
  final double? rocAuc;
  final double? prAuc;

  /// `null` for the demo-stub rules, which were never evaluated.
  final ModelTestMetrics? metrics;
}
