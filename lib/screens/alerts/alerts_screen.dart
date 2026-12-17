import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/app_mode.dart';
import '../../models/transaction.dart';
import '../../providers/transaction_provider.dart';
import '../../services/demo_transaction_service.dart';
import '../../theme/app_colors.dart';
import '../../widgets/alert_card.dart';
import '../../widgets/transaction_state_gate.dart';
import '../transactions/transaction_details_screen.dart';

/// Displays derived medium- and high-risk alerts from [TransactionProvider],
/// sorted with high risk first and newest records first.
class AlertsScreen extends StatefulWidget {
  const AlertsScreen({super.key});

  @override
  State<AlertsScreen> createState() => _AlertsScreenState();
}

class _AlertsScreenState extends State<AlertsScreen> {
  bool _showOnlyUnreviewed = true;

  Future<void> _confirmMarkAllReviewed(
    BuildContext context,
    int unreviewedCount,
  ) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          backgroundColor: AppColors.white,
          title: const Text(
            'Mark all as reviewed?',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          content: Text(
            AppMode.pick(
              'This will mark $unreviewedCount potentially suspicious sample alerts as reviewed for this session.',
              'This will mark $unreviewedCount potentially suspicious alerts as reviewed.',
            ),
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 14,
              height: 1.4,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.textSecondary,
              ),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.navyPrimary,
                foregroundColor: AppColors.white,
              ),
              child: const Text('Confirm'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !context.mounted) {
      return;
    }

    context.read<TransactionProvider>().markAllAlertsReviewed();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text('Marked all alerts as reviewed'),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  void _openTransactionDetails(Transaction transaction) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (BuildContext context) => TransactionDetailsScreen(
          transactionId: transaction.id,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final TransactionProvider provider = context.watch<TransactionProvider>();
    final List<Transaction> allAlerts = provider.alerts;
    final int unreviewedCount = provider.unreviewedAlertCount;
    final List<Transaction> visibleAlerts = _showOnlyUnreviewed
        ? allAlerts.where((Transaction tx) => !tx.reviewed).toList()
        : allAlerts;

    return Scaffold(
      backgroundColor: AppColors.subtleBlueBackground,
      appBar: AppBar(
        title: const Text('Alerts'),
        actions: [
          TextButton(
            onPressed:
                provider.status != TransactionStatus.ready ||
                    unreviewedCount == 0
                ? null
                : () => _confirmMarkAllReviewed(context, unreviewedCount),
            style: TextButton.styleFrom(
              foregroundColor: AppColors.white,
              disabledForegroundColor: AppColors.textOnNavyMuted.withValues(
                alpha: 0.5,
              ),
            ),
            child: const Text(
              'Mark all as reviewed',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: TransactionStateGate(
          status: provider.status,
          errorMessage: provider.errorMessage,
          onRetry: provider.retry,
          child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                  child: Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Potentially suspicious activity',
                          style: TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.infoBlueSoft,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          AppMode.pick('Sample data', 'Live data'),
                          style: const TextStyle(
                            color: AppColors.navyPrimary,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 4,
                  ),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _buildFilterChip(
                        label: 'Unreviewed',
                        selected: _showOnlyUnreviewed,
                        onTap: () {
                          setState(() {
                            _showOnlyUnreviewed = true;
                          });
                        },
                      ),
                      _buildFilterChip(
                        label: 'All',
                        selected: !_showOnlyUnreviewed,
                        onTap: () {
                          setState(() {
                            _showOnlyUnreviewed = false;
                          });
                        },
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
                  child: Text(
                    AppMode.pick(
                      'Derived from sample records (not push notifications or confirmed fraud) • ${visibleAlerts.length} shown',
                      'Flagged by the model (risk indications, not confirmed fraud) • ${visibleAlerts.length} shown',
                    ),
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ),
                Expanded(
                  child: visibleAlerts.isEmpty
                      ? _EmptyAlertsView(
                          showingUnreviewedOnly: _showOnlyUnreviewed,
                          onShowAll: () {
                            setState(() {
                              _showOnlyUnreviewed = false;
                            });
                          },
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                          itemCount: visibleAlerts.length,
                          itemBuilder: (BuildContext context, int index) {
                            final Transaction tx = visibleAlerts[index];
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: AlertCard(
                                transaction: tx,
                                reason:
                                    DemoTransactionService.sampleAlertReasonFor(
                                      tx,
                                    ),
                                onTap: () => _openTransactionDetails(tx),
                              ),
                            );
                          },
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

  Widget _buildFilterChip({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      showCheckmark: false,
      selectedColor: AppColors.navyPrimary,
      backgroundColor: AppColors.white,
      side: BorderSide(
        color: selected ? AppColors.navyPrimary : AppColors.borderSubtle,
      ),
      labelStyle: TextStyle(
        color: selected ? AppColors.white : AppColors.textPrimary,
        fontSize: 13,
        fontWeight: FontWeight.w600,
      ),
    );
  }
}

class _EmptyAlertsView extends StatelessWidget {
  const _EmptyAlertsView({
    required this.showingUnreviewedOnly,
    required this.onShowAll,
  });

  final bool showingUnreviewedOnly;
  final VoidCallback onShowAll;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.check_circle_outline_rounded,
                  size: 46,
                  color: AppColors.safeGreen,
                ),
                const SizedBox(height: 12),
                Text(
                  showingUnreviewedOnly ? 'All caught up' : 'No alerts available',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  showingUnreviewedOnly
                      ? AppMode.pick(
                          'All potentially suspicious sample alerts have been reviewed.',
                          'All potentially suspicious alerts have been reviewed.',
                        )
                      : AppMode.pick(
                          'No medium- or high-risk sample records were found.',
                          'No medium- or high-risk transactions yet.',
                        ),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 13,
                  ),
                ),
                if (showingUnreviewedOnly) ...[
                  const SizedBox(height: 14),
                  TextButton(
                    onPressed: onShowAll,
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.navyPrimary,
                    ),
                    child: const Text(
                      'Show all alerts',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
