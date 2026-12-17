import '../models/risk_assessment.dart';
import '../models/risk_input.dart';
import '../models/transaction.dart';
import 'demo_transaction_service.dart';
import 'transaction_repository.dart';

/// In-memory demo implementation of [TransactionRepository] using sample data
/// and an artificial delay to simulate network latency.
class DemoTransactionRepository implements TransactionRepository {
  DemoTransactionRepository({
    this.delay = const Duration(milliseconds: 500),
    bool failFirstFetch = false,
  }) : _failNextFetch = failFirstFetch,
       _records = List<Transaction>.from(
         DemoTransactionService.sampleTransactions,
       );

  final Duration delay;
  bool _failNextFetch;
  final List<Transaction> _records;
  int _nextGeneratedNumber = 2001;

  Future<void> _simulateLatency() async {
    if (delay > Duration.zero) {
      await Future<void>.delayed(delay);
    }
  }

  /// Restores the initial demo sample records and ID counter (used on logout).
  void reset() {
    _records
      ..clear()
      ..addAll(DemoTransactionService.sampleTransactions);
    _nextGeneratedNumber = 2001;
  }

  @override
  Future<List<Transaction>> fetchTransactions() async {
    await _simulateLatency();

    if (_failNextFetch) {
      _failNextFetch = false;
      throw Exception('Simulated network error while loading sample data.');
    }

    return List<Transaction>.unmodifiable(_records);
  }

  @override
  Future<Transaction> fetchTransaction(String id) async {
    await _simulateLatency();

    for (final Transaction tx in _records) {
      if (tx.id == id) {
        return tx;
      }
    }
    throw StateError('Transaction $id not found.');
  }

  @override
  Future<Transaction> setReviewed(String id, bool reviewed) async {
    final int index = _records.indexWhere((Transaction tx) => tx.id == id);
    if (index == -1) {
      throw StateError('Transaction $id not found.');
    }

    final Transaction updated = _records[index].copyWith(reviewed: reviewed);
    _records[index] = updated;
    return updated;
  }

  @override
  Future<Transaction> addTransaction(
    RiskInput input,
    RiskAssessment result,
  ) async {
    while (_records.any(
      (Transaction tx) => tx.id == 'TXN-$_nextGeneratedNumber',
    )) {
      _nextGeneratedNumber++;
    }

    final DateTime now = DateTime.now();
    final DateTime timestamp = DateTime(
      now.year,
      now.month,
      now.day,
      input.hourOfDay,
      now.minute,
    );

    final Transaction created = Transaction(
      id: 'TXN-$_nextGeneratedNumber',
      type: input.type,
      amount: input.amount,
      dateTime: timestamp,
      riskLevel: result.level,
    );
    _nextGeneratedNumber++;

    _records.insert(0, created);
    return created;
  }
}
