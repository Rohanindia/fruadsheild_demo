import 'package:material_ui/material_ui.dart';

import '../models/dashboard_summary.dart';
import '../models/transaction.dart';

/// Builds the Home dashboard summary from the signed-in user's real
/// transactions (backend connected). Every number shown is computed here from
/// application data, never hard-coded.
class LiveDashboardService {
  LiveDashboardService._();

  /// Security score: 100, minus 15 for each unreviewed high-risk transaction
  /// and 5 for each unreviewed medium-risk one, never below 0.
  static int securityScore(List<Transaction> transactions) {
    int score = 100;
    for (final Transaction tx in transactions) {
      if (tx.reviewed) {
        continue;
      }
      if (tx.riskLevel == RiskLevel.high) {
        score -= 15;
      } else if (tx.riskLevel == RiskLevel.medium) {
        score -= 5;
      }
    }
    return score.clamp(0, 100);
  }

  static String ratingFor(int score) {
    if (score >= 80) {
      return 'Strong Protection';
    }
    if (score >= 50) {
      return 'Needs Attention';
    }
    return 'At Risk';
  }

  static DashboardSummary build({
    required String userName,
    required List<Transaction> transactions,
  }) {
    final int score = securityScore(transactions);
    final int low = transactions
        .where((Transaction tx) => tx.riskLevel == RiskLevel.low)
        .length;
    final int flagged = transactions.length - low;
    final int toReview = transactions
        .where((Transaction tx) => tx.riskLevel != RiskLevel.low && !tx.reviewed)
        .length;

    return DashboardSummary(
      userName: userName,
      securityScore: score,
      scoreRating: ratingFor(score),
      transactionsChecked: transactions.length,
      safeTransactions: low,
      flaggedTransactions: flagged,
      isRuleGuardActive: true,
      isLive: true,
      indicators: [
        const SecurityIndicatorItem(
          title: 'Backend connected',
          description: 'Signed in to the FraudShield server. Records are stored in PostgreSQL.',
          statusLabel: 'Online',
          icon: Icons.cloud_done_outlined,
          isHealthy: true,
        ),
        const SecurityIndicatorItem(
          title: 'ML Risk Engine',
          description: 'Each check is scored by the trained PaySim model through the Python service.',
          statusLabel: 'Active',
          icon: Icons.psychology_outlined,
          isHealthy: true,
        ),
        SecurityIndicatorItem(
          title: 'Alerts to review',
          description: toReview == 0
              ? 'No high- or medium-risk transactions are waiting for review.'
              : '$toReview high- or medium-risk transaction${toReview == 1 ? ' is' : 's are'} waiting for review.',
          statusLabel: toReview == 0 ? 'All clear' : 'Review',
          icon: Icons.notifications_active_outlined,
          isHealthy: toReview == 0,
        ),
      ],
    );
  }
}
