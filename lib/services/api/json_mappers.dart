import '../../models/risk_assessment.dart';
import '../../models/transaction.dart';

/// Converts backend JSON (see docs/API_CONTRACT.md) into app models.
///
/// The backend's enum values (`payment`, `cashOut`, `low`, ...) are the same
/// as the Dart enum names, so `byName` maps them directly.

TransactionType transactionTypeFromApi(Object? raw) {
  try {
    return TransactionType.values.byName('$raw');
  } on ArgumentError {
    throw FormatException('Unknown transaction type from server: $raw');
  }
}

RiskLevel riskLevelFromApi(Object? raw) {
  try {
    return RiskLevel.values.byName('$raw'.toLowerCase());
  } on ArgumentError {
    throw FormatException('Unknown risk level from server: $raw');
  }
}

double? _toDouble(Object? value) => value is num ? value.toDouble() : null;

List<String> _toStringList(Object? value) =>
    value is List ? value.map((dynamic e) => '$e').toList() : const <String>[];

/// Maps a `Transaction` or `TransactionDetail` JSON object.
Transaction transactionFromJson(Map<String, dynamic> json) {
  return Transaction(
    id: json['id'] as String,
    type: transactionTypeFromApi(json['type']),
    amount: (json['amount'] as num).toDouble(),
    dateTime: DateTime.parse(json['dateTime'] as String).toLocal(),
    riskLevel: riskLevelFromApi(json['riskLevel']),
    reviewed: json['reviewed'] as bool? ?? false,
    explanation: json['explanation'] as String?,
    indicators: json.containsKey('indicators')
        ? _toStringList(json['indicators'])
        : null,
    modelName: json['modelName'] as String?,
    riskScore: _toDouble(json['riskScore']),
  );
}

/// Maps the `POST /api/risk/assess` response.
RiskAssessment riskAssessmentFromJson(Map<String, dynamic> json) {
  final dynamic saved = json['transaction'];
  return RiskAssessment(
    level: riskLevelFromApi(json['level']),
    explanation: json['explanation'] as String? ?? '',
    indicators: _toStringList(json['indicators']),
    modelName: json['modelName'] as String?,
    probability: _toDouble(json['riskScore']),
    savedTransaction: saved is Map<String, dynamic>
        ? transactionFromJson(saved)
        : null,
  );
}

/// The backend accepts an optional country code plus exactly 10 digits,
/// e.g. `+91 9876543210` or `9876543210`.
String normalizeMobileForApi(String input) {
  final String digits = input.replaceAll(RegExp(r'[^0-9]'), '');
  if (digits.length <= 10) {
    return digits;
  }
  final String local = digits.substring(digits.length - 10);
  final String country = digits.substring(0, digits.length - 10);
  return '+$country $local';
}
