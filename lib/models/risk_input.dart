import 'transaction.dart';

/// Immutable input values submitted from the Check Risk form.
class RiskInput {
  const RiskInput({
    required this.type,
    required this.amount,
    required this.hourOfDay,
    required this.senderBalanceBefore,
  });

  final TransactionType type;
  final double amount;
  final int hourOfDay;
  final double senderBalanceBefore;
}
