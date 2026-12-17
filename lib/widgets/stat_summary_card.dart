import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// Reusable rounded fintech metric card used on the dashboard grid.
class StatSummaryCard extends StatelessWidget {
  const StatSummaryCard({
    required this.label,
    required this.value,
    required this.caption,
    required this.icon,
    required this.accentColor,
    required this.accentBackground,
    super.key,
  });

  final String label;
  final String value;
  final String caption;
  final IconData icon;
  final Color accentColor;
  final Color accentBackground;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: accentBackground,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                icon,
                color: accentColor,
                size: 20,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              value,
              style: textTheme.headlineSmall?.copyWith(
                fontSize: 24,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              caption,
              style: textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}
