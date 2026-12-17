import 'package:material_ui/material_ui.dart';

import '../models/dashboard_summary.dart';

/// Provides static sample dashboard data until the Spring Boot REST API and
/// Python ML service are integrated in later phases.
class DemoDashboardService {
  DemoDashboardService._();

  static const DashboardSummary sampleSummary = DashboardSummary(
    userName: 'MCA Demo User',
    securityScore: 92,
    scoreRating: 'Strong Protection',
    transactionsChecked: 24,
    safeTransactions: 22,
    flaggedTransactions: 2,
    isRuleGuardActive: true,
    indicators: [
      SecurityIndicatorItem(
        title: 'Demo Mode Active',
        description: 'Using local sample records with no real bank or UPI link.',
        statusLabel: 'Safe Sandbox',
        icon: Icons.verified_user_outlined,
        isHealthy: true,
      ),
      SecurityIndicatorItem(
        title: 'Rule Baseline Ready',
        description: 'Threshold & velocity checks prepared for Phase 3–5.',
        statusLabel: 'Configured',
        icon: Icons.rule_rounded,
        isHealthy: true,
      ),
      SecurityIndicatorItem(
        title: 'ML Risk Engine',
        description: 'PaySim model training & Spring Boot API connect later.',
        statusLabel: 'Pending Setup',
        icon: Icons.psychology_outlined,
        isHealthy: false,
      ),
    ],
  );
}
