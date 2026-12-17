import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import '../models/transaction.dart';
import '../models/transaction_analytics.dart';
import '../theme/app_colors.dart';

/// Bar chart displaying the count of transactions for each [TransactionType].
class TransactionTypeBarChartCard extends StatelessWidget {
  const TransactionTypeBarChartCard({
    required this.analytics,
    super.key,
  });

  final TransactionAnalytics analytics;

  String _shortLabel(TransactionType type) => switch (type) {
    TransactionType.payment => 'Pay',
    TransactionType.transfer => 'Transfer',
    TransactionType.cashOut => 'Cash Out',
    TransactionType.cashIn => 'Cash In',
    TransactionType.debit => 'Debit',
  };

  @override
  Widget build(BuildContext context) {
    final List<TransactionType> types = TransactionType.values;
    final int maxCount = types.fold<int>(
      1,
      (int maxVal, TransactionType type) =>
          math.max(maxVal, analytics.countByType[type] ?? 0),
    );
    final double maxY = (maxCount + 1).toDouble();
    final double yInterval = maxCount <= 5
        ? 1.0
        : (maxCount / 4).ceilToDouble();

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 14),
        child: SizedBox(
          height: 220,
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
                  getTooltipColor: (_) => AppColors.navyPrimary,
                  tooltipBorderRadius: BorderRadius.circular(8),
                  getTooltipItem: (
                    BarChartGroupData group,
                    int groupIndex,
                    BarChartRodData rod,
                    int rodIndex,
                  ) {
                    final TransactionType type = types[group.x];
                    return BarTooltipItem(
                      '${type.label}: ${rod.toY.toInt()}',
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
                    reservedSize: 30,
                    getTitlesWidget: (double value, TitleMeta meta) {
                      final int index = value.toInt();
                      if (index < 0 || index >= types.length) {
                        return const SizedBox.shrink();
                      }
                      return SideTitleWidget(
                        meta: meta,
                        child: Text(
                          _shortLabel(types[index]),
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
                for (int i = 0; i < types.length; i++)
                  BarChartGroupData(
                    x: i,
                    barRods: [
                      BarChartRodData(
                        toY: (analytics.countByType[types[i]] ?? 0).toDouble(),
                        color: AppColors.navyPrimary,
                        width: 22,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(6),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
