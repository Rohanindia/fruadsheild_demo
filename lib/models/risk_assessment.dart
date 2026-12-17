import 'transaction.dart';

/// Result returned by a [RiskAssessmentService] implementation.
///
/// In demo mode only [level], [explanation] and [indicators] are set. With the
/// backend connected, [modelName], [probability] and [savedTransaction] (the
/// record the backend stored automatically) are filled in too.
class RiskAssessment {
  const RiskAssessment({
    required this.level,
    required this.explanation,
    required this.indicators,
    this.modelName,
    this.probability,
    this.savedTransaction,
  });

  final RiskLevel level;
  final String explanation;
  final List<String> indicators;

  /// Model that produced the result, e.g. `paysim_rf_v1` or `demo-stub`.
  final String? modelName;

  /// Fraud probability (0 to 1) from the ML model; `null` for rule-based results.
  final double? probability;

  /// Transaction saved by the backend during assessment; `null` in demo mode.
  final Transaction? savedTransaction;

  /// True when the backend already stored this assessment in history.
  bool get isSaved => savedTransaction != null;
}
