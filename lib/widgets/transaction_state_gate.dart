import 'package:material_ui/material_ui.dart';

import '../providers/transaction_provider.dart';
import '../theme/app_colors.dart';
import 'primary_button.dart';

/// Reusable wrapper that displays a loading spinner or error/retry card based
/// on [TransactionStatus], or renders [child] when data is ready.
class TransactionStateGate extends StatelessWidget {
  const TransactionStateGate({
    required this.status,
    required this.onRetry,
    required this.child,
    this.errorMessage,
    super.key,
  });

  final TransactionStatus status;
  final String? errorMessage;
  final VoidCallback onRetry;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return switch (status) {
      TransactionStatus.loading => const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(color: AppColors.navyPrimary),
              SizedBox(height: 16),
              Text(
                'Loading transactions...',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
      TransactionStatus.error => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.fraudRedSoft,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Icon(
                        Icons.error_outline_rounded,
                        size: 36,
                        color: AppColors.fraudRed,
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Could not load transactions',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      errorMessage ??
                          'Something went wrong while loading transaction records.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 14,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 20),
                    PrimaryButton(
                      label: 'Retry',
                      onPressed: onRetry,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
      TransactionStatus.ready => child,
    };
  }
}
