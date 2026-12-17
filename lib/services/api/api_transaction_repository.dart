import '../../models/risk_assessment.dart';
import '../../models/risk_input.dart';
import '../../models/transaction.dart';
import '../transaction_repository.dart';
import 'api_client.dart';
import 'json_mappers.dart';

/// [TransactionRepository] backed by `/api/transactions`.
class ApiTransactionRepository implements TransactionRepository {
  ApiTransactionRepository(this._client);

  final ApiClient _client;

  @override
  Future<List<Transaction>> fetchTransactions() async {
    final dynamic json = await _client.get('/api/transactions');
    final List<dynamic> rows =
        (json as Map<String, dynamic>)['transactions'] as List<dynamic>;
    return rows
        .map((dynamic row) => transactionFromJson(row as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<Transaction> fetchTransaction(String id) async {
    final dynamic json = await _client.get(
      '/api/transactions/${Uri.encodeComponent(id)}',
    );
    return transactionFromJson(json as Map<String, dynamic>);
  }

  @override
  Future<Transaction> setReviewed(String id, bool reviewed) async {
    final dynamic json = await _client.patch(
      '/api/transactions/${Uri.encodeComponent(id)}/review',
      body: <String, dynamic>{'reviewed': reviewed},
    );
    return transactionFromJson(json as Map<String, dynamic>);
  }

  /// The backend saves every assessment during `POST /api/risk/assess`, so this
  /// only returns the record it already stored.
  @override
  Future<Transaction> addTransaction(
    RiskInput input,
    RiskAssessment result,
  ) async {
    final Transaction? saved = result.savedTransaction;
    if (saved == null) {
      throw StateError('Assessment was not saved by the server.');
    }
    return saved;
  }
}
