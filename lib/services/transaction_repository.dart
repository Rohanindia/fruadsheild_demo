import '../models/risk_assessment.dart';
import '../models/risk_input.dart';
import '../models/transaction.dart';

/// Abstract data source contract for reading and updating transactions.
///
/// Screens and [TransactionProvider] depend only on this interface so the demo
/// repository can be swapped for a Spring Boot REST implementation later.
abstract class TransactionRepository {
  Future<List<Transaction>> fetchTransactions();

  Future<Transaction> fetchTransaction(String id);

  Future<Transaction> setReviewed(String id, bool reviewed);

  Future<Transaction> addTransaction(RiskInput input, RiskAssessment result);
}
