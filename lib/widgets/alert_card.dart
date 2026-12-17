import 'package:material_ui/material_ui.dart';

import '../models/transaction.dart';
import '../theme/app_colors.dart';
import '../utils/formatters.dart';
import 'risk_badge.dart';

/// Card representing a derived potentially suspicious alert in the Alerts tab.
class AlertCard extends StatelessWidget {
  const AlertCard({
    required this.transaction,
    required this.reason,
    required this.onTap,
    super.key,
  });

  final Transaction transaction;
  final String reason;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final RiskLevel riskLevel = transaction.riskLevel;
    final bool isReviewed = transaction.reviewed;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Left color accent bar reflecting Medium (amber) or High (red).
              Container(
                width: 4,
                color: riskLevel.foregroundColor,
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: riskLevel.backgroundColor,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(
                              transaction.type.icon,
                              size: 18,
                              color: riskLevel.foregroundColor,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  transaction.type.label,
                                  style: const TextStyle(
                                    color: AppColors.textPrimary,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  '${transaction.id} • ${formatTransactionDate(transaction.dateTime)}',
                                  style: const TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            formatAmount(transaction.amount),
                            style: const TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        reason,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          RiskBadge(riskLevel: riskLevel),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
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
                            child: Text(
                              isReviewed ? 'Reviewed' : 'Pending',
                              style: TextStyle(
                                color: isReviewed
                                    ? AppColors.safeGreen
                                    : AppColors.textSecondary,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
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
      ),
    );
  }
}
