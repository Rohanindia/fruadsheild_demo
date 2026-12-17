import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/transaction.dart';
import '../../providers/transaction_provider.dart';
import '../../providers/user_provider.dart';
import '../../services/demo_transaction_service.dart';
import '../../theme/app_colors.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/section_header.dart';
import '../../widgets/transaction_detail_header_card.dart';

/// Displays details, risk summary and warning indicators for the transaction
/// identified by [transactionId] from [TransactionProvider].
///
/// With the backend connected it loads the model's explanation, indicators
/// and fraud probability; in demo mode it shows sample indicators.
class TransactionDetailsScreen extends StatefulWidget {
  const TransactionDetailsScreen({
    required this.transactionId,
    super.key,
  });

  final String transactionId;

  @override
  State<TransactionDetailsScreen> createState() =>
      _TransactionDetailsScreenState();
}

class _TransactionDetailsScreenState extends State<TransactionDetailsScreen> {
  String get transactionId => widget.transactionId;

  @override
  void initState() {
    super.initState();
    if (!context.read<UserProvider>().isDemo) {
      final TransactionProvider provider = context.read<TransactionProvider>();
      final Transaction? cached = provider.findById(transactionId);
      if (cached == null || !cached.hasModelDetails) {
        provider.loadDetail(transactionId);
      }
    }
  }

  Future<void> _copyTransactionId(BuildContext context, String id) async {
    await Clipboard.setData(ClipboardData(text: id));
    if (!context.mounted) {
      return;
    }

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Copied $id to clipboard'),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final bool isDemo = context.select<UserProvider, bool>(
      (UserProvider provider) => provider.isDemo,
    );
    final Transaction? transaction = context
        .watch<TransactionProvider>()
        .findById(transactionId);

    if (transaction == null) {
      return Scaffold(
        backgroundColor: AppColors.subtleBlueBackground,
        appBar: AppBar(title: const Text('Transaction Details')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.error_outline_rounded,
                      size: 40,
                      color: AppColors.fraudRed,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Transaction $transactionId was not found.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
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

    final RiskLevel riskLevel = transaction.riskLevel;
    final bool fromModel = transaction.hasModelDetails;
    final bool loadingDetails = !isDemo && !fromModel;
    final List<String> indicators = loadingDetails
        ? const <String>[]
        : transaction.indicators ??
              DemoTransactionService.sampleIndicatorsFor(riskLevel);
    final double? score = transaction.riskScore;
    final String indicatorSource = loadingDetails
        ? 'Loading model details…'
        : !fromModel
        ? 'Sample indicators, not real model output'
        : 'From ${transaction.modelName ?? 'the model'}'
              '${score == null ? '' : ' · fraud probability ${(score * 100).toStringAsFixed(1)}%'}';

    return Scaffold(
      backgroundColor: AppColors.subtleBlueBackground,
      appBar: AppBar(
        title: const Text('Transaction Details'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TransactionDetailHeaderCard(
                    transaction: transaction,
                    onCopyId: () => _copyTransactionId(context, transaction.id),
                  ),
                  const SizedBox(height: 24),
                  const SectionHeader(title: 'Risk summary'),
                  const SizedBox(height: 10),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: riskLevel.backgroundColor,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              riskLevel == RiskLevel.low
                                  ? Icons.verified_user_outlined
                                  : Icons.warning_amber_rounded,
                              color: riskLevel.foregroundColor,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              transaction.explanation ?? riskLevel.summaryMessage,
                              style: const TextStyle(
                                color: AppColors.textPrimary,
                                fontSize: 14,
                                height: 1.45,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  SectionHeader(
                    title: 'Warning indicators',
                    subtitle: indicatorSource,
                  ),
                  const SizedBox(height: 10),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      child: Column(
                        children: [
                          for (int i = 0; i < indicators.length; i++) ...[
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Padding(
                                    padding: const EdgeInsets.only(top: 6),
                                    child: Icon(
                                      Icons.circle,
                                      size: 8,
                                      color: riskLevel.foregroundColor,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      indicators[i],
                                      style: const TextStyle(
                                        color: AppColors.textPrimary,
                                        fontSize: 14,
                                        height: 1.4,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (i < indicators.length - 1)
                              const Divider(
                                height: 1,
                                color: AppColors.borderSubtle,
                              ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  PrimaryButton(
                    label: transaction.reviewed
                        ? 'Unmark as reviewed'
                        : 'Mark as reviewed',
                    onPressed: () {
                      context.read<TransactionProvider>().toggleReviewed(
                        transaction.id,
                      );
                    },
                  ),
                  const SizedBox(height: 10),
                  Text(
                    fromModel
                        ? 'Reviewed status is saved to your account. A risk level is an indication, not proof of fraud.'
                        : 'Sample data: reviewed status updates the shared transaction list for this session.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
