import 'package:material_ui/material_ui.dart';

/// Represents a single system or security status line item on the dashboard.
class SecurityIndicatorItem {
  const SecurityIndicatorItem({
    required this.title,
    required this.description,
    required this.statusLabel,
    required this.icon,
    required this.isHealthy,
  });

  final String title;
  final String description;
  final String statusLabel;
  final IconData icon;
  final bool isHealthy;
}

/// Immutable model holding the summary metrics shown on the Home Dashboard.
class DashboardSummary {
  const DashboardSummary({
    required this.userName,
    required this.securityScore,
    required this.scoreRating,
    required this.transactionsChecked,
    required this.safeTransactions,
    required this.flaggedTransactions,
    required this.isRuleGuardActive,
    required this.indicators,
    this.isLive = false,
  });

  /// True when computed from the signed-in user's real records (backend
  /// connected); false for the built-in sample summary.
  final bool isLive;

  final String userName;
  final int securityScore;
  final String scoreRating;
  final int transactionsChecked;
  final int safeTransactions;
  final int flaggedTransactions;
  final bool isRuleGuardActive;
  final List<SecurityIndicatorItem> indicators;

  /// Returns a safe score clamped between 0 and 100 for display.
  int get safeScore => securityScore.clamp(0, 100);

  /// Normalized 0.0 to 1.0 progress value for progress indicators.
  double get scoreProgress => safeScore / 100.0;
}
