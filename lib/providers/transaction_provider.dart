import 'dart:collection';

import 'package:flutter/foundation.dart';

import '../models/risk_assessment.dart';
import '../models/risk_input.dart';
import '../models/transaction.dart';
import '../services/transaction_repository.dart';

/// Loading status for [TransactionProvider] data operations.
enum TransactionStatus {
  loading,
  ready,
  error,
}

/// Shared state holder for transactions, derived alerts, and loading/error state.
///
/// Depends strictly on the abstract [TransactionRepository] injected through its
/// constructor so demo storage can be swapped for a REST API cleanly.
class TransactionProvider extends ChangeNotifier {
  TransactionProvider({
    required this._repository,
    this._onReset,
    bool autoLoad = true,
  }) {
    if (autoLoad) {
      loadTransactions();
    }
  }

  final TransactionRepository _repository;
  final VoidCallback? _onReset;

  List<Transaction> _transactions = <Transaction>[];
  TransactionStatus _status = TransactionStatus.loading;
  String? _errorMessage;

  TransactionStatus get status => _status;
  String? get errorMessage => _errorMessage;
  bool get isLoading => _status == TransactionStatus.loading;
  bool get hasError => _status == TransactionStatus.error;

  /// Read-only view of all loaded transactions. Returning an [UnmodifiableListView]
  /// prevents UI code from mutating the list directly without notifying listeners.
  UnmodifiableListView<Transaction> get transactions =>
      UnmodifiableListView<Transaction>(_transactions);

  /// Count of high-risk (suspicious) transactions.
  int get suspiciousCount => highRiskCount;

  /// Count of high-risk transactions.
  int get highRiskCount => _transactions
      .where((Transaction tx) => tx.riskLevel == RiskLevel.high)
      .length;

  /// Derived list of medium- and high-risk alerts, sorted with high risk first
  /// and newest transactions first within each risk tier.
  List<Transaction> get alerts {
    final List<Transaction> result = _transactions
        .where(
          (Transaction tx) =>
              tx.riskLevel == RiskLevel.medium ||
              tx.riskLevel == RiskLevel.high,
        )
        .toList();

    result.sort((Transaction a, Transaction b) {
      if (a.riskLevel != b.riskLevel) {
        return a.riskLevel == RiskLevel.high ? -1 : 1;
      }
      return b.dateTime.compareTo(a.dateTime);
    });

    return List<Transaction>.unmodifiable(result);
  }

  /// Count of derived alerts that have not yet been marked as reviewed.
  int get unreviewedAlertCount => _transactions
      .where(
        (Transaction tx) =>
            (tx.riskLevel == RiskLevel.medium ||
                tx.riskLevel == RiskLevel.high) &&
            !tx.reviewed,
      )
      .length;

  /// Loads (or reloads) transactions from [_repository], updating [status].
  Future<void> loadTransactions() async {
    _status = TransactionStatus.loading;
    _errorMessage = null;
    notifyListeners();

    try {
      final List<Transaction> fetched = await _repository.fetchTransactions();
      _transactions = List<Transaction>.from(fetched);
      _status = TransactionStatus.ready;
      _errorMessage = null;
    } catch (_) {
      _status = TransactionStatus.error;
      _errorMessage = 'Unable to load transactions. Please try again.';
    } finally {
      notifyListeners();
    }
  }

  /// Retries loading transactions after an error.
  Future<void> retry() => loadTransactions();

  /// Returns the matching [Transaction] for [id], or `null` if not found.
  Transaction? findById(String id) {
    for (final Transaction tx in _transactions) {
      if (tx.id == id) {
        return tx;
      }
    }
    return null;
  }

  /// Saves a newly assessed [RiskInput] and [RiskAssessment] through [_repository].
  Future<Transaction> addTransaction(
    RiskInput input,
    RiskAssessment result,
  ) async {
    final Transaction created = await _repository.addTransaction(input, result);
    _transactions.insert(0, created);
    notifyListeners();
    return created;
  }

  /// Marks the transaction with [id] as reviewed.
  Future<void> markReviewed(String id) => _setReviewed(id, reviewed: true);

  /// Toggles the reviewed status of the transaction with [id].
  Future<void> toggleReviewed(String id) => _setReviewed(id);

  Future<void> _setReviewed(String id, {bool? reviewed}) async {
    final int index = _transactions.indexWhere(
      (Transaction tx) => tx.id == id,
    );
    if (index == -1) {
      return;
    }

    final Transaction current = _transactions[index];
    final bool nextReviewed = reviewed ?? !current.reviewed;
    if (current.reviewed == nextReviewed) {
      return;
    }

    final Transaction updated = await _repository.setReviewed(id, nextReviewed);
    _transactions[index] = updated;
    notifyListeners();
  }

  /// Marks all medium- and high-risk alerts as reviewed.
  Future<void> markAllAlertsReviewed() async {
    bool changed = false;
    for (int i = 0; i < _transactions.length; i++) {
      final Transaction tx = _transactions[i];
      final bool isAlert =
          tx.riskLevel == RiskLevel.medium || tx.riskLevel == RiskLevel.high;
      if (isAlert && !tx.reviewed) {
        _transactions[i] = await _repository.setReviewed(tx.id, true);
        changed = true;
      }
    }

    if (changed) {
      notifyListeners();
    }
  }

  /// Resets repository state (if provided) and reloads initial transactions.
  Future<void> reset() async {
    _onReset?.call();
    await loadTransactions();
  }

  /// Forgets all loaded records without reloading (used on logout when the
  /// backend is connected, because a reload would need a signed-in user).
  void clear() {
    _transactions = <Transaction>[];
    _status = TransactionStatus.loading;
    _errorMessage = null;
    notifyListeners();
  }

  /// Fetches the full record for [id] (with model explanation and indicators)
  /// and replaces the cached row. Returns `null` if it cannot be loaded.
  Future<Transaction?> loadDetail(String id) async {
    try {
      final Transaction detail = await _repository.fetchTransaction(id);
      final int index = _transactions.indexWhere(
        (Transaction tx) => tx.id == id,
      );
      if (index != -1) {
        _transactions[index] = detail;
        notifyListeners();
      }
      return detail;
    } catch (_) {
      return null;
    }
  }
}
