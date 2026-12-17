import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import '../models/transaction.dart';
import '../models/transaction_analytics.dart';
import '../theme/app_colors.dart';

/// Donut chart showing risk distribution using [PieChart] plus an accessible
/// legend displaying each tier's label and count.
class RiskDistributionChartCard extends StatefulWidget {
  const RiskDistributionChartCard({
    required this.analytics,
    super.key,
  });

  final TransactionAnalytics analytics;

  @override
  State<RiskDistributionChartCard> createState() =>
      _RiskDistributionChartCardState();
}

class _RiskDistributionChartCardState extends State<RiskDistributionChartCard> {
  int? _touchedIndex;

  @override
  Widget build(BuildContext context) {
    final List<RiskLevel> activeLevels = RiskLevel.values
        .where((RiskLevel level) => (widget.analytics.countByRisk[level] ?? 0) > 0)
        .toList();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final Widget donut = SizedBox(
              width: 180,
              height: 180,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  PieChart(
                    PieChartData(
                      sectionsSpace: 3,
                      centerSpaceRadius: 44,
                      startDegreeOffset: -90,
                      pieTouchData: PieTouchData(
                        touchCallback: (
                          FlTouchEvent event,
                          PieTouchResponse? response,
                        ) {
                          setState(() {
                            if (!event.isInterestedForInteractions ||
                                response == null ||
                                response.touchedSection == null) {
                              _touchedIndex = null;
                              return;
                            }
                            _touchedIndex =
                                response.touchedSection!.touchedSectionIndex;
                          });
                        },
                      ),
                      sections: [
                        for (int i = 0; i < activeLevels.length; i++)
                          _buildSection(
                            level: activeLevels[i],
                            count:
                                widget.analytics.countByRisk[activeLevels[i]] ??
                                0,
                            isTouched: i == _touchedIndex,
                          ),
                      ],
                    ),
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '${widget.analytics.total}',
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const Text(
                        'Total',
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );

            final Widget legend = Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                for (int i = 0; i < RiskLevel.values.length; i++) ...[
                  _LegendRow(
                    level: RiskLevel.values[i],
                    count:
                        widget.analytics.countByRisk[RiskLevel.values[i]] ?? 0,
                    total: widget.analytics.total,
                  ),
                  if (i < RiskLevel.values.length - 1)
                    const SizedBox(height: 10),
                ],
              ],
            );

            if (constraints.maxWidth < 400) {
              return Column(
                children: [
                  donut,
                  const SizedBox(height: 20),
                  legend,
                ],
              );
            }

            return Row(
              children: [
                donut,
                const SizedBox(width: 24),
                Expanded(child: legend),
              ],
            );
          },
        ),
      ),
    );
  }

  PieChartSectionData _buildSection({
    required RiskLevel level,
    required int count,
    required bool isTouched,
  }) {
    return PieChartSectionData(
      value: count.toDouble(),
      color: level.foregroundColor,
      radius: isTouched ? 46 : 38,
      title: '$count',
      titleStyle: const TextStyle(
        color: AppColors.white,
        fontSize: 13,
        fontWeight: FontWeight.w700,
      ),
    );
  }
}

class _LegendRow extends StatelessWidget {
  const _LegendRow({
    required this.level,
    required this.count,
    required this.total,
  });

  final RiskLevel level;
  final int count;
  final int total;

  @override
  Widget build(BuildContext context) {
    final int percent = total == 0 ? 0 : ((count / total) * 100).round();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: level.backgroundColor.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              color: level.foregroundColor,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              '${level.label} risk',
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Text(
            '$count ($percent%)',
            style: TextStyle(
              color: level.foregroundColor,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
