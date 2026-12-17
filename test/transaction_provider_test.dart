import 'package:flutter_test/flutter_test.dart';

import 'package:fraudshield/models/risk_assessment.dart';
import 'package:fraudshield/models/risk_input.dart';
import 'package:fraudshield/models/transaction.dart';
import 'package:fraudshield/providers/transaction_provider.dart';
import 'package:fraudshield/services/demo_transaction_repository.dart';
import 'package:fraudshield/services/demo_transaction_service.dart';
import 'package:fraudshield/services/transaction_repository.dart';

class _FakeTransactionRepository implements TransactionRepository {
  _FakeTransactionRepository({
    List<Transaction>? seed,
    this.shouldFailFetch = false,
  }) : _items = List<Transaction>.from(
         seed ?? DemoTransactionService.sampleTransactions,
       );

  final List<Transaction> _items;
  bool shouldFailFetch;
  int _nextId = 2001;

  @override
  Future<List<Transaction>> fetchTransactions() async {
    if (shouldFailFetch) {
      throw Exception('Fake fetch error');
    }
    return List<Transaction>.unmodifiable(_items);
  }

  @override
  Future<Transaction> fetchTransaction(String id) async {
    return _items.firstWhere((Transaction tx) => tx.id == id);
  }

  @override
  Future<Transaction> setReviewed(String id, bool reviewed) async {
    final int index = _items.indexWhere((Transaction tx) => tx.id == id);
    final Transaction updated = _items[index].copyWith(reviewed: reviewed);
    _items[index] = updated;
    return updated;
  }

  @override
  Future<Transaction> addTransaction(
    RiskInput input,
    RiskAssessment result,
  ) async {
    final Transaction created = Transaction(
      id: 'TXN-${_nextId++}',
      type: input.type,
      amount: input.amount,
      dateTime: DateTime(2026, 12, 12, input.hourOfDay, 0),
      riskLevel: result.level,
    );
    _items.insert(0, created);
    return created;
  }
}

void main() {
  group('DemoTransactionRepository', () {
    test('failFirstFetch fails once then succeeds on retry', () async {
      final DemoTransactionRepository repo = DemoTransactionRepository(
        delay: Duration.zero,
        failFirstFetch: true,
      );

      await expectLater(repo.fetchTransactions(), throwsException);

      final List<Transaction> secondAttempt = await repo.fetchTransactions();
      expect(
        secondAttempt.length,
        DemoTransactionService.sampleTransactions.length,
      );
    });
  });

  group('TransactionProvider', () {
    test('tracks loading, ready, error, and retry transitions via fake repo', () async {
      final _FakeTransactionRepository fakeRepo = _FakeTransactionRepository(
        shouldFailFetch: true,
      );
      final TransactionProvider provider = TransactionProvider(
        repository: fakeRepo,
        autoLoad: false,
      );

      final List<TransactionStatus> seenStatuses = [];
      provider.addListener(() {
        seenStatuses.add(provider.status);
      });

      expect(provider.status, TransactionStatus.loading);

      await provider.loadTransactions();
      expect(seenStatuses, [TransactionStatus.loading, TransactionStatus.error]);
      expect(provider.hasError, isTrue);
      expect(provider.errorMessage, isNotNull);
      expect(provider.transactions, isEmpty);

      // Recover fake repository and retry.
      fakeRepo.shouldFailFetch = false;
      await provider.retry();

      expect(provider.status, TransactionStatus.ready);
      expect(provider.hasError, isFalse);
      expect(provider.errorMessage, isNull);
      expect(provider.transactions.length, 15);
    });

    test('loads sample transactions and computes suspiciousCount', () async {
      final TransactionProvider provider = TransactionProvider(
        repository: _FakeTransactionRepository(),
        autoLoad: false,
      );
      await provider.loadTransactions();

      expect(
        provider.transactions.length,
        DemoTransactionService.sampleTransactions.length,
      );
      expect(provider.suspiciousCount, 4);
      expect(provider.findById('TXN-1002')?.riskLevel, RiskLevel.high);
      expect(provider.findById('MISSING-ID'), isNull);
    });

    test('exposes an unmodifiable transactions list', () async {
      final TransactionProvider provider = TransactionProvider(
        repository: _FakeTransactionRepository(),
        autoLoad: false,
      );
      await provider.loadTransactions();

      expect(
        () => provider.transactions.add(
          Transaction(
            id: 'TXN-9999',
            type: TransactionType.payment,
            amount: 100,
            dateTime: DateTime(2026, 12, 12),
            riskLevel: RiskLevel.low,
          ),
        ),
        throwsUnsupportedError,
      );
    });

    test('toggleReviewed updates item via copyWith and notifies listeners', () async {
      final TransactionProvider provider = TransactionProvider(
        repository: _FakeTransactionRepository(),
        autoLoad: false,
      );
      await provider.loadTransactions();

      int notificationCount = 0;
      provider.addListener(() {
        notificationCount++;
      });

      expect(provider.findById('TXN-1002')?.reviewed, isFalse);

      await provider.toggleReviewed('TXN-1002');
      expect(provider.findById('TXN-1002')?.reviewed, isTrue);
      expect(notificationCount, 1);

      await provider.toggleReviewed('TXN-1002');
      expect(provider.findById('TXN-1002')?.reviewed, isFalse);
      expect(notificationCount, 2);
    });

    test('markReviewed is idempotent and ignores unknown IDs', () async {
      final TransactionProvider provider = TransactionProvider(
        repository: _FakeTransactionRepository(),
        autoLoad: false,
      );
      await provider.loadTransactions();

      int notificationCount = 0;
      provider.addListener(() {
        notificationCount++;
      });

      await provider.markReviewed('TXN-1001');
      expect(provider.findById('TXN-1001')?.reviewed, isTrue);
      expect(notificationCount, 1);

      await provider.markReviewed('TXN-1001');
      expect(notificationCount, 1);

      await provider.toggleReviewed('TXN-DOES-NOT-EXIST');
      expect(notificationCount, 1);
    });

    test('derives alerts sorted by high risk first then newest dateTime', () async {
      final TransactionProvider provider = TransactionProvider(
        repository: _FakeTransactionRepository(),
        autoLoad: false,
      );
      await provider.loadTransactions();

      final List<Transaction> alerts = provider.alerts;

      expect(provider.highRiskCount, 4);
      expect(alerts.length, 8);
      expect(provider.unreviewedAlertCount, 8);

      expect(
        alerts.every(
          (Transaction tx) =>
              tx.riskLevel == RiskLevel.high ||
              tx.riskLevel == RiskLevel.medium,
        ),
        isTrue,
      );
      expect(
        alerts.sublist(0, 4).map((Transaction tx) => tx.id).toList(),
        ['TXN-1002', 'TXN-1006', 'TXN-1010', 'TXN-1015'],
      );
      expect(
        alerts.sublist(4, 8).map((Transaction tx) => tx.id).toList(),
        ['TXN-1003', 'TXN-1007', 'TXN-1009', 'TXN-1013'],
      );
    });

    test('unreviewedAlertCount and markAllAlertsReviewed update correctly', () async {
      final TransactionProvider provider = TransactionProvider(
        repository: _FakeTransactionRepository(),
        autoLoad: false,
      );
      await provider.loadTransactions();

      int notificationCount = 0;
      provider.addListener(() {
        notificationCount++;
      });

      await provider.toggleReviewed('TXN-1002');
      expect(provider.unreviewedAlertCount, 7);
      expect(notificationCount, 1);

      await provider.markAllAlertsReviewed();
      expect(provider.unreviewedAlertCount, 0);
      expect(notificationCount, 2);

      expect(provider.findById('TXN-1001')?.reviewed, isFalse);

      await provider.markAllAlertsReviewed();
      expect(notificationCount, 2);
    });

    test('addTransaction and reset update repository and counts', () async {
      final DemoTransactionRepository demoRepo = DemoTransactionRepository(
        delay: Duration.zero,
      );
      final TransactionProvider provider = TransactionProvider(
        repository: demoRepo,
        onReset: demoRepo.reset,
        autoLoad: false,
      );
      await provider.loadTransactions();

      int notificationCount = 0;
      provider.addListener(() {
        notificationCount++;
      });

      final Transaction first = await provider.addTransaction(
        const RiskInput(
          type: TransactionType.transfer,
          amount: 32000,
          hourOfDay: 12,
          senderBalanceBefore: 50000,
        ),
        const RiskAssessment(
          level: RiskLevel.high,
          explanation: 'Test high',
          indicators: ['A', 'B'],
        ),
      );
      final Transaction second = await provider.addTransaction(
        const RiskInput(
          type: TransactionType.payment,
          amount: 500,
          hourOfDay: 12,
          senderBalanceBefore: 5000,
        ),
        const RiskAssessment(
          level: RiskLevel.low,
          explanation: 'Test low',
          indicators: ['A', 'B'],
        ),
      );

      expect(first.id, 'TXN-2001');
      expect(second.id, 'TXN-2002');
      expect(provider.transactions.first.id, 'TXN-2002');
      expect(provider.highRiskCount, 5);
      expect(provider.unreviewedAlertCount, 9);
      expect(notificationCount, 2);

      await provider.toggleReviewed('TXN-1002');
      await provider.reset();

      expect(provider.transactions.length, 15);
      expect(provider.findById('TXN-2001'), isNull);
      expect(provider.findById('TXN-1002')?.reviewed, isFalse);
      expect(provider.highRiskCount, 4);
      expect(provider.unreviewedAlertCount, 8);
    });
  });
}
