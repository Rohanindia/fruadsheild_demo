import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/admin_models.dart';
import '../../theme/app_colors.dart';

/// Up to two initials for an avatar.
String initialsOf(String name) {
  final List<String> parts = name
      .trim()
      .split(RegExp(r'\s+'))
      .where((String p) => p.isNotEmpty)
      .toList();
  if (parts.isEmpty) {
    return 'U';
  }
  if (parts.length == 1) {
    return parts.first[0].toUpperCase();
  }
  return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
}

/// Shows a spinner while [future] runs, an error with Retry if it fails,
/// and [builder]'s content when it succeeds.
class AdminFutureView<T> extends StatelessWidget {
  const AdminFutureView({
    required this.future,
    required this.onRetry,
    required this.builder,
    super.key,
  });

  final Future<T> future;
  final Future<void> Function() onRetry;
  final Widget Function(BuildContext context, T data) builder;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<T>(
      future: future,
      builder: (BuildContext context, AsyncSnapshot<T> snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError || !snapshot.hasData) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.cloud_off_outlined,
                    size: 40,
                    color: AppColors.textSecondary,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    '${snapshot.error ?? 'No data received.'}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: onRetry,
                    icon: const Icon(Icons.refresh_rounded),
                    label: const Text('Retry'),
                  ),
                ],
              ),
            ),
          );
        }
        return builder(context, snapshot.data as T);
      },
    );
  }
}

/// Centered icon and message for empty, unavailable or informational states.
class AdminMessage extends StatelessWidget {
  const AdminMessage({required this.icon, required this.message, super.key});

  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: AppColors.infoBlueSoft.withValues(alpha: 0.5),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(icon, color: AppColors.navyPrimary, size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 13,
                  height: 1.4,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Small rounded label, e.g. ADMIN.
class AdminPill extends StatelessWidget {
  const AdminPill({required this.label, super.key});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.infoBlueSoft,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: AppColors.navyPrimary,
          fontSize: 10,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}

/// One headline number for [AdminKpiGrid].
class AdminKpi {
  const AdminKpi({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    this.caption,
  });

  final String label;
  final String value;
  final String? caption;
  final IconData icon;
  final Color color;
}

/// Two-column grid of headline numbers.
class AdminKpiGrid extends StatelessWidget {
  const AdminKpiGrid({required this.items, super.key});

  final List<AdminKpi> items;

  @override
  Widget build(BuildContext context) {
    final List<Widget> rows = <Widget>[];
    for (int i = 0; i < items.length; i += 2) {
      rows.add(
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: _KpiTile(kpi: items[i])),
              const SizedBox(width: 12),
              Expanded(
                child: i + 1 < items.length
                    ? _KpiTile(kpi: items[i + 1])
                    : const SizedBox.shrink(),
              ),
            ],
          ),
        ),
      );
      if (i + 2 < items.length) {
        rows.add(const SizedBox(height: 12));
      }
    }
    return Column(children: rows);
  }
}

class _KpiTile extends StatelessWidget {
  const _KpiTile({required this.kpi});

  final AdminKpi kpi;

  @override
  Widget build(BuildContext context) {
    final String? caption = kpi.caption;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: kpi.color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(kpi.icon, color: kpi.color, size: 18),
            ),
            const SizedBox(height: 12),
            Text(
              kpi.value,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 22,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.4,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              kpi.label,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (caption != null) ...[
              const SizedBox(height: 2),
              Text(
                caption,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 11,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Bars per day: all assessed transactions next to the high-risk ones.
class DailyTrendChartCard extends StatelessWidget {
  const DailyTrendChartCard({required this.days, super.key});

  final List<DailyCount> days;

  static const List<String> _weekdays = <String>[
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];

  @override
  Widget build(BuildContext context) {
    final int maxCount = days.fold<int>(
      1,
      (int maxVal, DailyCount d) => math.max(maxVal, d.total),
    );
    final double maxY = (maxCount + 1).toDouble();
    final double yInterval = maxCount <= 5
        ? 1.0
        : (maxCount / 4).ceilToDouble();

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                _LegendDot(color: AppColors.navyPrimary, label: 'All assessed'),
                SizedBox(width: 16),
                _LegendDot(color: AppColors.fraudRed, label: 'High risk'),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 200,
              child: BarChart(
                BarChartData(
                  alignment: BarChartAlignment.spaceAround,
                  maxY: maxY,
                  minY: 0,
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: false,
                    horizontalInterval: yInterval,
                    getDrawingHorizontalLine: (double value) => const FlLine(
                      color: AppColors.borderSubtle,
                      strokeWidth: 1,
                    ),
                  ),
                  borderData: FlBorderData(show: false),
                  barTouchData: BarTouchData(
                    enabled: true,
                    touchTooltipData: BarTouchTooltipData(
                      getTooltipColor: (_) => AppColors.textPrimary,
                      tooltipBorderRadius: BorderRadius.circular(8),
                      getTooltipItem: (
                        BarChartGroupData group,
                        int groupIndex,
                        BarChartRodData rod,
                        int rodIndex,
                      ) {
                        final DailyCount d = days[group.x];
                        return BarTooltipItem(
                          rodIndex == 0
                              ? '${d.total} assessed'
                              : '${d.highRisk} high risk',
                          const TextStyle(
                            color: AppColors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        );
                      },
                    ),
                  ),
                  titlesData: FlTitlesData(
                    topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 28,
                        interval: yInterval,
                        getTitlesWidget: (double value, TitleMeta meta) {
                          if (value != value.roundToDouble() || value > maxY) {
                            return const SizedBox.shrink();
                          }
                          return SideTitleWidget(
                            meta: meta,
                            child: Text(
                              '${value.toInt()}',
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 11,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 28,
                        getTitlesWidget: (double value, TitleMeta meta) {
                          final int index = value.toInt();
                          if (index < 0 || index >= days.length) {
                            return const SizedBox.shrink();
                          }
                          return SideTitleWidget(
                            meta: meta,
                            child: Text(
                              _weekdays[days[index].date.weekday - 1],
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  barGroups: [
                    for (int i = 0; i < days.length; i++)
                      BarChartGroupData(
                        x: i,
                        barsSpace: 3,
                        barRods: [
                          BarChartRodData(
                            toY: days[i].total.toDouble(),
                            color: AppColors.navyPrimary,
                            width: 10,
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(4),
                            ),
                          ),
                          BarChartRodData(
                            toY: days[i].highRisk.toDouble(),
                            color: AppColors.fraudRed,
                            width: 10,
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(4),
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(
            color: AppColors.textSecondary,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

/// Blue hero card naming the live model and its thresholds.
class ModelHeroCard extends StatelessWidget {
  const ModelHeroCard({required this.info, super.key});

  final ModelInfo info;

  @override
  Widget build(BuildContext context) {
    final double? high = info.highThreshold;
    final double? medium = info.mediumThreshold;
    final String? algorithm = info.algorithm;
    final String? trainedAt = info.trainedAt;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.navyPrimary, AppColors.navySecondary],
        ),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.psychology_outlined, color: AppColors.white, size: 22),
              SizedBox(width: 8),
              Text(
                'Live model',
                style: TextStyle(
                  color: AppColors.textOnNavyMuted,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            info.modelName,
            style: const TextStyle(
              color: AppColors.white,
              fontSize: 24,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.4,
            ),
          ),
          if (algorithm != null) ...[
            const SizedBox(height: 4),
            Text(
              algorithm,
              style: const TextStyle(color: AppColors.textOnNavyMuted, fontSize: 13),
            ),
          ],
          if (trainedAt != null) ...[
            const SizedBox(height: 2),
            Text(
              'Trained $trainedAt',
              style: const TextStyle(color: AppColors.textOnNavyMuted, fontSize: 12),
            ),
          ],
          if (high != null && medium != null) ...[
            const SizedBox(height: 14),
            Text(
              'High risk at p ≥ ${high.toStringAsFixed(3)} · Medium at p ≥ ${medium.toStringAsFixed(3)}',
              style: const TextStyle(
                color: AppColors.white,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// 2 × 2 confusion matrix: rows are the truth, columns the prediction.
class ConfusionMatrixCard extends StatelessWidget {
  const ConfusionMatrixCard({required this.metrics, super.key});

  final ModelTestMetrics metrics;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            const Row(
              children: [
                SizedBox(width: 96),
                Expanded(child: _HeaderCell('Flagged')),
                SizedBox(width: 8),
                Expanded(child: _HeaderCell('Not flagged')),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                const SizedBox(width: 96, child: _RowLabel('Fraud')),
                Expanded(
                  child: _MatrixCell(
                    value: metrics.truePositives,
                    caption: 'caught',
                    good: true,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _MatrixCell(
                    value: metrics.falseNegatives,
                    caption: 'missed',
                    good: false,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                const SizedBox(width: 96, child: _RowLabel('Legitimate')),
                Expanded(
                  child: _MatrixCell(
                    value: metrics.falsePositives,
                    caption: 'false alarms',
                    good: false,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _MatrixCell(
                    value: metrics.trueNegatives,
                    caption: 'passed',
                    good: true,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _HeaderCell extends StatelessWidget {
  const _HeaderCell(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      textAlign: TextAlign.center,
      style: const TextStyle(
        color: AppColors.textSecondary,
        fontSize: 12,
        fontWeight: FontWeight.w700,
      ),
    );
  }
}

class _RowLabel extends StatelessWidget {
  const _RowLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        color: AppColors.textPrimary,
        fontSize: 13,
        fontWeight: FontWeight.w700,
      ),
    );
  }
}

class _MatrixCell extends StatelessWidget {
  const _MatrixCell({
    required this.value,
    required this.caption,
    required this.good,
  });

  final int value;
  final String caption;
  final bool good;

  @override
  Widget build(BuildContext context) {
    final Color fg = good ? AppColors.safeGreen : AppColors.fraudRed;
    final Color bg = good ? AppColors.safeGreenSoft : AppColors.fraudRedSoft;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      decoration: BoxDecoration(
        color: value == 0 && !good ? AppColors.subtleBlueBackground : bg,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Text(
            '$value',
            style: TextStyle(
              color: value == 0 && !good ? AppColors.textSecondary : fg,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            caption,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}
