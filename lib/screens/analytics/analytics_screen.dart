import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/app_mode.dart';
import '../../models/transaction.dart';
import '../../models/transaction_analytics.dart';
import '../../providers/transaction_provider.dart';
import '../../theme/app_colors.dart';
import '../../widgets/risk_distribution_chart_card.dart';
import '../../widgets/section_header.dart';
import '../../widgets/stat_summary_card.dart';
import '../../widgets/transaction_state_gate.dart';
import '../../widgets/transaction_type_bar_chart_card.dart';

/// Displays derived transaction analytics, charts, a copyable report summary,
/// and an honest model performance placeholder.
class AnalyticsScreen extends StatelessWidget {
  const AnalyticsScreen({super.key});

  Future<void> _copyReport(
    BuildContext context,
    TransactionAnalytics analytics,
  ) async {
    await Clipboard.setData(
      ClipboardData(text: analytics.toPlainTextReport()),
    );
    if (!context.mounted) {
      return;
    }

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text('Copied report summary to clipboard'),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final TransactionProvider provider = context.watch<TransactionProvider>();
    final List<Transaction> transactions = provider.transactions;
    final TransactionAnalytics analytics = TransactionAnalytics.from(
      transactions,
    );

    return Scaffold(
      backgroundColor: AppColors.subtleBlueBackground,
      appBar: AppBar(
        title: const Text('Analytics'),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 16),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: AppColors.navySecondary,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              AppMode.pick('Sample data', 'Live data'),
              style: const TextStyle(
                color: AppColors.white,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: TransactionStateGate(
          status: provider.status,
          errorMessage: provider.errorMessage,
          onRetry: provider.retry,
          child: analytics.total == 0
              ? const _EmptyAnalyticsView()
              : SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 720),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.infoBlueSoft,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.borderSubtle),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.info_outline_rounded,
                                size: 18,
                                color: AppColors.navyPrimary,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  AppMode.pick(
                                    'Sample data — charts update live from session transactions.',
                                    'Live data — charts are computed from your assessed transactions.',
                                  ),
                                  style: const TextStyle(
                                    color: AppColors.navyPrimary,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        _AnalyticsSummaryGrid(analytics: analytics),
                        const SizedBox(height: 24),
                        SectionHeader(
                          title: 'Risk Distribution',
                          subtitle: AppMode.pick(
                            'Sample data breakdown by risk level',
                            'Your transactions by risk level',
                          ),
                        ),
                        const SizedBox(height: 10),
                        RiskDistributionChartCard(analytics: analytics),
                        const SizedBox(height: 24),
                        SectionHeader(
                          title: 'Transactions by Type',
                          subtitle: AppMode.pick(
                            'PaySim categories (sample data)',
                            'PaySim categories',
                          ),
                        ),
                        const SizedBox(height: 10),
                        TransactionTypeBarChartCard(analytics: analytics),
                        const SizedBox(height: 24),
                        SectionHeader(
                          title: 'Report summary',
                          subtitle: AppMode.pick(
                            'Plain-text sample report',
                            'Plain-text report',
                          ),
                          trailing: TextButton.icon(
                            onPressed: () => _copyReport(context, analytics),
                            style: TextButton.styleFrom(
                              foregroundColor: AppColors.navyPrimary,
                            ),
                            icon: const Icon(Icons.copy_rounded, size: 16),
                            label: const Text(
                              'Copy report',
                              style: TextStyle(fontWeight: FontWeight.w700),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                for (
                                  int i = 0;
                                  i < analytics.summaryLines.length;
                                  i++
                                ) ...[
                                  Text(
                                    analytics.summaryLines[i],
                                    style: const TextStyle(
                                      color: AppColors.textPrimary,
                                      fontSize: 13,
                                      height: 1.45,
                                    ),
                                  ),
                                  if (i < analytics.summaryLines.length - 1)
                                    const SizedBox(height: 6),
                                ],
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),
                        const SectionHeader(
                          title: 'Model performance',
                          subtitle: 'Pending ML evaluation (Phase 5)',
                        ),
                        const SizedBox(height: 10),
                        const Card(
                          child: Padding(
                            padding: EdgeInsets.all(16),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  Icons.science_outlined,
                                  size: 20,
                                  color: AppColors.navyPrimary,
                                ),
                                SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    'Precision, recall, F1-score and false-positive rate will appear here after the models are evaluated on the frozen test set.',
                                    style: TextStyle(
                                      color: AppColors.textSecondary,
                                      fontSize: 13,
                                      height: 1.45,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                    ),
                  ),
                ),
              ),
        ),
      ),
    );
  }
}

class _AnalyticsSummaryGrid extends StatelessWidget {
  const _AnalyticsSummaryGrid({required this.analytics});

  final TransactionAnalytics analytics;

  @override
  Widget build(BuildContext context) {
    final List<Widget> tiles = [
      StatSummaryCard(
        label: 'Total Analysed',
        value: '${analytics.total}',
        caption: AppMode.pick('Sample data', 'Assessed'),
        icon: Icons.analytics_outlined,
        accentColor: AppColors.navyPrimary,
        accentBackground: AppColors.infoBlueSoft,
      ),
      StatSummaryCard(
        label: 'High-Risk',
        value: '${analytics.highRiskCount}',
        caption: AppMode.pick('Sample alerts', 'Alerts'),
        icon: Icons.error_outline_rounded,
        accentColor: AppColors.fraudRed,
        accentBackground: AppColors.fraudRedSoft,
      ),
      StatSummaryCard(
        label: 'Medium-Risk',
        value: '${analytics.mediumRiskCount}',
        caption: AppMode.pick('Sample alerts', 'Alerts'),
        icon: Icons.warning_amber_rounded,
        accentColor: AppColors.warningAmber,
        accentBackground: AppColors.warningAmberSoft,
      ),
      StatSummaryCard(
        label: 'Reviewed',
        value: '${analytics.reviewedPercentRounded}%',
        caption: '${analytics.reviewedCount} of ${analytics.total} records',
        icon: Icons.task_alt_rounded,
        accentColor: AppColors.safeGreen,
        accentBackground: AppColors.safeGreenSoft,
      ),
    ];

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        if (constraints.maxWidth < 340) {
          return Column(
            children: [
              for (int i = 0; i < tiles.length; i++) ...[
                tiles[i],
                if (i < tiles.length - 1) const SizedBox(height: 12),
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
                  Expanded(child: tiles[0]),
                  const SizedBox(width: 12),
                  Expanded(child: tiles[1]),
                ],
              ),
            ),
            const SizedBox(height: 12),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: tiles[2]),
                  const SizedBox(width: 12),
                  Expanded(child: tiles[3]),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _EmptyAnalyticsView extends StatelessWidget {
  const _EmptyAnalyticsView();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: const Card(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.bar_chart_rounded,
                    size: 46,
                    color: AppColors.textSecondary,
                  ),
                  SizedBox(height: 12),
                  Text(
                    'No transactions to analyse',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  SizedBox(height: 6),
                  Text(
                    'Save a transaction from Check Risk or add sample records to view charts and summaries.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 13,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
