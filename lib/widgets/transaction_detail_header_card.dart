import 'package:material_ui/material_ui.dart';

import '../core/app_mode.dart';
import '../models/transaction.dart';
import '../theme/app_colors.dart';
import '../utils/formatters.dart';
import 'risk_badge.dart';

/// Prominent header card on Transaction Details showing core record fields,
/// copyable transaction ID, risk badge, and local review status chip.
class TransactionDetailHeaderCard extends StatelessWidget {
  const TransactionDetailHeaderCard({
    required this.transaction,
    required this.onCopyId,
    super.key,
  });

  final Transaction transaction;
  final VoidCallback onCopyId;

  @override
  Widget build(BuildContext context) {
    final bool isReviewed = transaction.reviewed;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.infoBlueSoft,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    transaction.type.icon,
                    color: AppColors.navyPrimary,
                    size: 26,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        transaction.type.label,
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        AppMode.pick(
                          'Sample transaction record',
                          'Assessed transaction record',
                        ),
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                RiskBadge(riskLevel: transaction.riskLevel),
              ],
            ),
            const SizedBox(height: 20),
            Text(
              formatAmount(transaction.amount),
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 30,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 16),
            const Divider(height: 1, color: AppColors.borderSubtle),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: Row(
                    children: [
                      const Icon(
                        Icons.tag_rounded,
                        size: 16,
                        color: AppColors.textSecondary,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          'ID: ${transaction.id}',
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Copy transaction ID',
                  onPressed: onCopyId,
                  icon: const Icon(
                    Icons.copy_rounded,
                    size: 18,
                    color: AppColors.navyPrimary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                const Icon(
                  Icons.schedule_rounded,
                  size: 16,
                  color: AppColors.textSecondary,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    formatTransactionDate(transaction.dateTime),
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: isReviewed
                    ? AppColors.safeGreenSoft
                    : AppColors.subtleBlueBackground,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: isReviewed
                      ? AppColors.safeGreen
                      : AppColors.borderSubtle,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    isReviewed
                        ? Icons.check_circle_rounded
                        : Icons.pending_outlined,
                    size: 15,
                    color: isReviewed
                        ? AppColors.safeGreen
                        : AppColors.textSecondary,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    isReviewed ? 'Reviewed' : 'Pending review',
                    style: TextStyle(
                      color: isReviewed
                          ? AppColors.safeGreen
                          : AppColors.textSecondary,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
