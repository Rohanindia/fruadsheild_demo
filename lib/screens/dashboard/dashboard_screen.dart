import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/dashboard_summary.dart';
import '../../providers/transaction_provider.dart';
import '../../providers/user_provider.dart';
import '../../services/demo_dashboard_service.dart';
import '../../services/live_dashboard_service.dart';
import '../../theme/app_colors.dart';
import '../../widgets/protection_status_card.dart';
import '../../widgets/section_header.dart';
import '../../widgets/security_score_card.dart';
import '../../widgets/stat_summary_card.dart';
import '../analytics/analytics_screen.dart';

/// Home Dashboard screen showing the FraudShield security overview.
///
/// In demo mode it shows the built-in sample summary. With the backend
/// connected it computes the summary from the user's real transactions.
class DashboardScreen extends StatelessWidget {
  const DashboardScreen({
    this.summary,
    this.onAlertsTap,
    super.key,
  });

  /// Fixed summary to show (used by tests); `null` picks sample or live data.
  final DashboardSummary? summary;
  final VoidCallback? onAlertsTap;

  void _showComingSoonMessage(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  DashboardSummary _effectiveSummary(BuildContext context, bool isDemo) {
    final DashboardSummary? fixed = summary;
    if (fixed != null) {
      return fixed;
    }
    if (isDemo) {
      return DemoDashboardService.sampleSummary;
    }
    final TransactionProvider provider = context.watch<TransactionProvider>();
    return LiveDashboardService.build(
      userName: context.watch<UserProvider>().profile.name,
      transactions: provider.transactions,
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isDemo = context.select<UserProvider, bool>(
      (UserProvider provider) => provider.isDemo,
    );
    final DashboardSummary summary = _effectiveSummary(context, isDemo);
    final int suspiciousCount = context.select<TransactionProvider, int>(
      (TransactionProvider provider) => provider.suspiciousCount,
    );
    final int toReviewCount = context.select<TransactionProvider, int>(
      (TransactionProvider provider) => provider.unreviewedAlertCount,
    );

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.white.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.shield_rounded,
                color: AppColors.white,
                size: 18,
              ),
            ),
            const SizedBox(width: 10),
            const Text('FraudShield'),
          ],
        ),
        actions: [
          if (!summary.isLive)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: AppColors.white.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(999),
              ),
              child: const Text(
                'DEMO',
                style: TextStyle(
                  color: AppColors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.6,
                ),
              ),
            ),
          IconButton(
            tooltip: 'Alerts preview',
            onPressed: onAlertsTap ??
                () => _showComingSoonMessage(
                  context,
                  'Fraud Alerts screen will be added in an upcoming feature step.',
                ),
            icon: const Icon(Icons.notifications_none_rounded),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _DashboardHeader(userName: summary.userName),
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 720),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SecurityScoreCard(summary: summary),
                        const SizedBox(height: 24),
                        SectionHeader(
                          title: 'Activity Snapshot',
                          subtitle: summary.isLive
                              ? 'Transactions you have assessed'
                              : 'Sample data metrics for UI layout preview',
                        ),
                        const SizedBox(height: 12),
                        _DashboardStatsGrid(
                          summary: summary,
                          suspiciousCount: suspiciousCount,
                          toReviewCount: toReviewCount,
                        ),
                        const SizedBox(height: 16),
                        _ViewAnalyticsCard(
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (BuildContext context) =>
                                    const AnalyticsScreen(),
                              ),
                            );
                          },
                        ),
                        const SizedBox(height: 24),
                        SectionHeader(
                          title: 'Protection Status',
                          subtitle: summary.isLive
                              ? 'Server, model and review status'
                              : 'System & sandbox checks',
                        ),
                        const SizedBox(height: 12),
                        ProtectionStatusCard(indicators: summary.indicators),
                        const SizedBox(height: 16),
                        _DemoDisclaimerCard(isLive: summary.isLive),
                        const SizedBox(height: 8),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Blue fintech-style header that continues the app bar, with rounded corners.
class _DashboardHeader extends StatelessWidget {
  const _DashboardHeader({required this.userName});

  final String userName;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 26),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppColors.navyPrimary, AppColors.navySecondary],
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Welcome to FraudShield!',
            style: TextStyle(
              color: AppColors.white,
              fontSize: 24,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.4,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Here is your digital transaction security overview ($userName).',
            style: const TextStyle(
              color: AppColors.textOnNavyMuted,
              fontSize: 14,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}

class _DashboardStatsGrid extends StatelessWidget {
  const _DashboardStatsGrid({
    required this.summary,
    required this.suspiciousCount,
    required this.toReviewCount,
  });

  final DashboardSummary summary;
  final int suspiciousCount;
  final int toReviewCount;

  @override
  Widget build(BuildContext context) {
    final bool live = summary.isLive;
    final List<Widget> cards = [
      StatSummaryCard(
        label: live ? 'Checked' : 'Reviewed',
        value: '${summary.transactionsChecked}',
        caption: live ? 'Transactions assessed' : 'Sample transactions',
        icon: Icons.receipt_long_rounded,
        accentColor: AppColors.navyPrimary,
        accentBackground: AppColors.infoBlueSoft,
      ),
      StatSummaryCard(
        label: 'Safe',
        value: '${summary.safeTransactions}',
        caption: live ? 'Low risk' : 'Low-risk sample',
        icon: Icons.check_circle_outline_rounded,
        accentColor: AppColors.safeGreen,
        accentBackground: AppColors.safeGreenSoft,
      ),
      StatSummaryCard(
        label: 'Suspicious',
        value: '$suspiciousCount',
        caption: live ? 'High-risk transactions' : 'High-risk sample data',
        icon: Icons.warning_amber_rounded,
        accentColor: AppColors.warningAmber,
        accentBackground: AppColors.warningAmberSoft,
      ),
      if (live)
        StatSummaryCard(
          label: 'To review',
          value: '$toReviewCount',
          caption: 'Unreviewed alerts',
          icon: Icons.fact_check_outlined,
          accentColor: AppColors.blueAccent,
          accentBackground: AppColors.infoBlueSoft,
        )
      else
        StatSummaryCard(
          label: 'Rule Guard',
          value: summary.isRuleGuardActive ? 'Active' : 'Paused',
          caption: 'Baseline checks',
          icon: Icons.gpp_good_outlined,
          accentColor: AppColors.blueAccent,
          accentBackground: AppColors.infoBlueSoft,
        ),
    ];

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        if (constraints.maxWidth < 340) {
          return Column(
            children: [
              for (int i = 0; i < cards.length; i++) ...[
                cards[i],
                if (i < cards.length - 1) const SizedBox(height: 12),
              ],
            ],
          );
        }

        return Column(
          children: [
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: cards[0]),
                  const SizedBox(width: 12),
                  Expanded(child: cards[1]),
                ],
              ),
            ),
            const SizedBox(height: 12),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: cards[2]),
                  const SizedBox(width: 12),
                  Expanded(child: cards[3]),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _ViewAnalyticsCard extends StatelessWidget {
  const _ViewAnalyticsCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.infoBlueSoft,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.bar_chart_rounded,
                  color: AppColors.navyPrimary,
                  size: 22,
                ),
              ),
              const SizedBox(width: 14),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'View analytics',
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Charts, risk breakdown, and sample report',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DemoDisclaimerCard extends StatelessWidget {
  const _DemoDisclaimerCard({required this.isLive});

  final bool isLive;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;

    return Card(
      color: AppColors.infoBlueSoft.withValues(alpha: 0.45),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            const Icon(
              Icons.lock_outline_rounded,
              color: AppColors.navyPrimary,
              size: 18,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                isLive
                    ? 'FraudShield analyses the transactions you enter. It does not connect to bank or UPI accounts or block payments, and a risk level is not proof of fraud.'
                    : 'Sandbox environment: sample data only. No real bank or UPI accounts are connected.',
                style: textTheme.bodySmall?.copyWith(
                  color: AppColors.navyPrimary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
