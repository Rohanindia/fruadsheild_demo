import '../models/admin_models.dart';
import '../models/transaction.dart';
import 'api/api_client.dart';
import 'api/json_mappers.dart';

/// Administrator data source: `/api/admin/*` (ADMIN role only).
class AdminService {
  AdminService(this._client);

  final ApiClient _client;

  Future<AdminStats> fetchStats() async {
    final Map<String, dynamic> json =
        await _client.get('/api/admin/stats') as Map<String, dynamic>;

    final Map<TransactionType, int> byType = <TransactionType, int>{};
    final dynamic rawByType = json['byType'];
    if (rawByType is Map) {
      rawByType.forEach((dynamic key, dynamic value) {
        byType[transactionTypeFromApi(key)] = (value as num).toInt();
      });
    }

    final List<DailyCount> days = (json['last7Days'] as List<dynamic>? ?? <dynamic>[])
        .map((dynamic raw) {
          final Map<String, dynamic> d = raw as Map<String, dynamic>;
          return DailyCount(
            date: DateTime.parse(d['date'] as String),
            total: (d['total'] as num).toInt(),
            highRisk: (d['highRisk'] as num).toInt(),
          );
        })
        .toList();

    return AdminStats(
      totalUsers: (json['totalUsers'] as num).toInt(),
      totalTransactions: (json['totalTransactions'] as num).toInt(),
      lowRisk: (json['lowRisk'] as num).toInt(),
      mediumRisk: (json['mediumRisk'] as num).toInt(),
      highRisk: (json['highRisk'] as num).toInt(),
      unreviewedHighRisk: (json['unreviewedHighRisk'] as num).toInt(),
      highRiskRate: (json['highRiskRate'] as num).toDouble(),
      byType: byType,
      last7Days: days,
    );
  }

  Future<List<AdminTransaction>> fetchTransactions({
    RiskLevel? riskLevel,
    bool? reviewed,
    String? search,
  }) async {
    final Map<String, String> query = <String, String>{
      if (riskLevel != null) 'riskLevel': riskLevel.name,
      if (reviewed != null) 'reviewed': '$reviewed',
      if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
    };
    final Map<String, dynamic> json =
        await _client.get('/api/admin/transactions', query: query)
            as Map<String, dynamic>;
    return (json['transactions'] as List<dynamic>)
        .map((dynamic raw) => _adminTransaction(raw as Map<String, dynamic>))
        .toList();
  }

  Future<AdminTransaction> setReviewed(String id, bool reviewed) async {
    final Map<String, dynamic> json =
        await _client.patch(
              '/api/admin/transactions/${Uri.encodeComponent(id)}/review',
              body: <String, dynamic>{'reviewed': reviewed},
            )
            as Map<String, dynamic>;
    return _adminTransaction(json);
  }

  Future<List<AdminUser>> fetchUsers() async {
    final Map<String, dynamic> json =
        await _client.get('/api/admin/users') as Map<String, dynamic>;
    return (json['users'] as List<dynamic>).map((dynamic raw) {
      final Map<String, dynamic> u = raw as Map<String, dynamic>;
      final String? created = u['createdAt'] as String?;
      return AdminUser(
        id: u['id'] as String,
        fullName: u['fullName'] as String,
        email: u['email'] as String,
        role: u['role'] as String? ?? 'USER',
        createdAt: created == null ? null : DateTime.parse(created).toLocal(),
        transactionCount: (u['transactionCount'] as num).toInt(),
        highRiskCount: (u['highRiskCount'] as num).toInt(),
      );
    }).toList();
  }

  Future<ModelInfo> fetchModelInfo() async {
    final Map<String, dynamic> json =
        await _client.get('/api/admin/model') as Map<String, dynamic>;
    final Map<String, dynamic>? dataset = json['dataset'] as Map<String, dynamic>?;
    final Map<String, dynamic>? thresholds =
        json['thresholds'] as Map<String, dynamic>?;
    final Map<String, dynamic>? test = json['test'] as Map<String, dynamic>?;
    final Map<String, dynamic>? atHigh =
        test?['at_high_threshold'] as Map<String, dynamic>?;
    final Map<String, dynamic>? cm =
        atHigh?['confusion_matrix'] as Map<String, dynamic>?;

    double? d(Map<String, dynamic>? m, String k) => (m?[k] as num?)?.toDouble();
    int? i(Map<String, dynamic>? m, String k) => (m?[k] as num?)?.toInt();

    return ModelInfo(
      modelName: json['modelName'] as String? ?? 'unknown',
      algorithm: json['algorithm'] as String?,
      trainedAt: json['trainedAt'] as String?,
      testRows: i(dataset, 'test_rows'),
      testFraudRows: i(dataset, 'test_fraud_rows'),
      highThreshold: d(thresholds, 'high'),
      mediumThreshold: d(thresholds, 'medium'),
      rocAuc: d(test, 'roc_auc'),
      prAuc: d(test, 'pr_auc'),
      metrics: (atHigh == null || cm == null)
          ? null
          : ModelTestMetrics(
              precision: d(atHigh, 'precision') ?? 0,
              recall: d(atHigh, 'recall') ?? 0,
              f1: d(atHigh, 'f1') ?? 0,
              falsePositiveRate: d(atHigh, 'false_positive_rate') ?? 0,
              truePositives: i(cm, 'tp') ?? 0,
              falsePositives: i(cm, 'fp') ?? 0,
              falseNegatives: i(cm, 'fn') ?? 0,
              trueNegatives: i(cm, 'tn') ?? 0,
            ),
    );
  }

  static AdminTransaction _adminTransaction(Map<String, dynamic> json) {
    return AdminTransaction(
      transaction: transactionFromJson(json),
      userId: json['userId'] as String,
      userName: json['userName'] as String,
      userEmail: json['userEmail'] as String,
    );
  }
}
