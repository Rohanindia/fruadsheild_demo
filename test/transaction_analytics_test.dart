import 'package:flutter_test/flutter_test.dart';

import 'package:fraudshield/models/transaction.dart';
import 'package:fraudshield/models/transaction_analytics.dart';

void main() {
  group('TransactionAnalytics', () {
    test('computes totals, risk counts, reviewed percentage, and type totals', () {
      final List<Transaction> sample = [
        Transaction(
          id: 'T1',
          type: TransactionType.payment,
          amount: 1000,
          dateTime: DateTime(2026, 12, 10),
          riskLevel: RiskLevel.low,
          reviewed: true,
        ),
        Transaction(
          id: 'T2',
          type: TransactionType.transfer,
          amount: 25000,
          dateTime: DateTime(2026, 12, 11),
          riskLevel: RiskLevel.high,
          reviewed: false,
        ),
        Transaction(
          id: 'T3',
          type: TransactionType.transfer,
          amount: 15000,
          dateTime: DateTime(2026, 12, 12),
          riskLevel: RiskLevel.high,
          reviewed: true,
        ),
        Transaction(
          id: 'T4',
          type: TransactionType.cashOut,
          amount: 8500,
          dateTime: DateTime(2026, 12, 12),
          riskLevel: RiskLevel.medium,
          reviewed: false,
        ),
      ];

      final TransactionAnalytics analytics = TransactionAnalytics.from(sample);

      expect(analytics.total, 4);
      expect(analytics.lowRiskCount, 1);
      expect(analytics.mediumRiskCount, 1);
      expect(analytics.highRiskCount, 2);
      expect(analytics.reviewedCount, 2);
      expect(analytics.reviewedPercentage, 50.0);
      expect(analytics.reviewedPercentRounded, 50);

      expect(analytics.countByType[TransactionType.payment], 1);
      expect(analytics.totalAmountByType[TransactionType.payment], 1000);
      expect(analytics.countByType[TransactionType.transfer], 2);
      expect(analytics.totalAmountByType[TransactionType.transfer], 40000);
      expect(analytics.countByType[TransactionType.cashOut], 1);
      expect(analytics.totalAmountByType[TransactionType.cashOut], 8500);
      expect(analytics.countByType[TransactionType.cashIn], 0);
      expect(analytics.totalAmountByType[TransactionType.cashIn], 0.0);
      expect(analytics.countByType[TransactionType.debit], 0);

      final String report = analytics.toPlainTextReport();
      expect(report, contains('Sample data'));
      expect(report, contains('Total analysed (sample data): 4'));
      expect(report, contains('Reviewed: 2 of 4 (50%)'));
    });

    test('handles empty transaction list cleanly', () {
      final TransactionAnalytics analytics = TransactionAnalytics.from(const []);

      expect(analytics.total, 0);
      expect(analytics.lowRiskCount, 0);
      expect(analytics.mediumRiskCount, 0);
      expect(analytics.highRiskCount, 0);
      expect(analytics.reviewedCount, 0);
      expect(analytics.reviewedPercentage, 0.0);
      expect(analytics.reviewedPercentRounded, 0);
    });
  });
}
