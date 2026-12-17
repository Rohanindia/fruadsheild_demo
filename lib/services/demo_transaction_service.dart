import '../models/transaction.dart';

/// Provides static sample transaction records for UI development.
///
/// These entries are illustrative mock records only and must NOT be presented
/// as live machine learning predictions or connected bank activity.
class DemoTransactionService {
  DemoTransactionService._();

  static final List<Transaction> sampleTransactions = [
    Transaction(
      id: 'TXN-1001',
      type: TransactionType.payment,
      amount: 1450.00,
      dateTime: DateTime(2026, 12, 12, 9, 45),
      riskLevel: RiskLevel.low,
    ),
    Transaction(
      id: 'TXN-1002',
      type: TransactionType.transfer,
      amount: 48500.00,
      dateTime: DateTime(2026, 12, 12, 8, 20),
      riskLevel: RiskLevel.high,
    ),
    Transaction(
      id: 'TXN-1003',
      type: TransactionType.cashOut,
      amount: 12000.00,
      dateTime: DateTime(2026, 12, 11, 21, 15),
      riskLevel: RiskLevel.medium,
    ),
    Transaction(
      id: 'TXN-1004',
      type: TransactionType.cashIn,
      amount: 6500.00,
      dateTime: DateTime(2026, 12, 11, 18, 5),
      riskLevel: RiskLevel.low,
    ),
    Transaction(
      id: 'TXN-1005',
      type: TransactionType.debit,
      amount: 890.50,
      dateTime: DateTime(2026, 12, 11, 14, 30),
      riskLevel: RiskLevel.low,
    ),
    Transaction(
      id: 'TXN-1006',
      type: TransactionType.cashOut,
      amount: 75000.00,
      dateTime: DateTime(2026, 12, 10, 23, 50),
      riskLevel: RiskLevel.high,
    ),
    Transaction(
      id: 'TXN-1007',
      type: TransactionType.transfer,
      amount: 9800.00,
      dateTime: DateTime(2026, 12, 10, 16, 40),
      riskLevel: RiskLevel.medium,
    ),
    Transaction(
      id: 'TXN-1008',
      type: TransactionType.payment,
      amount: 320.00,
      dateTime: DateTime(2026, 12, 10, 11, 12),
      riskLevel: RiskLevel.low,
    ),
    Transaction(
      id: 'TXN-1009',
      type: TransactionType.debit,
      amount: 15400.00,
      dateTime: DateTime(2026, 12, 9, 19, 25),
      riskLevel: RiskLevel.medium,
    ),
    Transaction(
      id: 'TXN-1010',
      type: TransactionType.transfer,
      amount: 92000.00,
      dateTime: DateTime(2026, 12, 9, 2, 18),
      riskLevel: RiskLevel.high,
    ),
    Transaction(
      id: 'TXN-1011',
      type: TransactionType.cashIn,
      amount: 3000.00,
      dateTime: DateTime(2026, 12, 8, 17, 10),
      riskLevel: RiskLevel.low,
    ),
    Transaction(
      id: 'TXN-1012',
      type: TransactionType.payment,
      amount: 2150.75,
      dateTime: DateTime(2026, 12, 8, 12, 55),
      riskLevel: RiskLevel.low,
    ),
    Transaction(
      id: 'TXN-1013',
      type: TransactionType.cashOut,
      amount: 18500.00,
      dateTime: DateTime(2026, 12, 7, 20, 42),
      riskLevel: RiskLevel.medium,
    ),
    Transaction(
      id: 'TXN-1014',
      type: TransactionType.debit,
      amount: 450.00,
      dateTime: DateTime(2026, 12, 7, 10, 5),
      riskLevel: RiskLevel.low,
    ),
    Transaction(
      id: 'TXN-1015',
      type: TransactionType.transfer,
      amount: 61200.00,
      dateTime: DateTime(2026, 12, 6, 22, 33),
      riskLevel: RiskLevel.high,
    ),
  ];

  /// Returns sample warning indicators for [riskLevel].
  ///
  /// These are static UI illustrations, not live ML feature attributions.
  static List<String> sampleIndicatorsFor(RiskLevel riskLevel) {
    return switch (riskLevel) {
      RiskLevel.low => const [
        'Amount falls within the typical range in sample data.',
        'Transaction type matches common baseline activity.',
        'Timestamp matches normal daytime pattern in sample data.',
      ],
      RiskLevel.medium => const [
        'Amount is moderately above the typical entry in sample data.',
        'Activity occurred outside standard daytime hours in sample data.',
        'Transaction pattern differs slightly from baseline records.',
      ],
      RiskLevel.high => const [
        'Amount is higher than the typical transfer in sample data.',
        'Transaction type and amount match high-variance sample records.',
        'Late-night timing differs from common patterns in sample data.',
      ],
    };
  }

  /// Returns a concise one-line sample reason for an alert card.
  ///
  /// Uses "potentially suspicious" wording and never claims confirmed fraud.
  static String sampleAlertReasonFor(Transaction transaction) {
    return switch (transaction.riskLevel) {
      RiskLevel.high =>
        'Potentially suspicious: unusually high amount in sample data.',
      RiskLevel.medium =>
        'Potentially suspicious: moderate variance from sample baseline.',
      RiskLevel.low => 'Sample activity within typical range.',
    };
  }
}
