import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// PaySim-aligned transaction types supported by FraudShield.
enum TransactionType {
  payment,
  transfer,
  cashOut,
  cashIn,
  debit;

  /// Human-readable label shown in list rows and detail headers.
  String get label => switch (this) {
    TransactionType.payment => 'Payment',
    TransactionType.transfer => 'Transfer',
    TransactionType.cashOut => 'Cash Out',
    TransactionType.cashIn => 'Cash In',
    TransactionType.debit => 'Debit',
  };

  /// Representative icon for each transaction type.
  IconData get icon => switch (this) {
    TransactionType.payment => Icons.payments_outlined,
    TransactionType.transfer => Icons.swap_horiz_rounded,
    TransactionType.cashOut => Icons.arrow_circle_up_rounded,
    TransactionType.cashIn => Icons.arrow_circle_down_rounded,
    TransactionType.debit => Icons.credit_card_outlined,
  };
}

/// Risk tiers assigned to reviewed transaction records.
enum RiskLevel {
  low,
  medium,
  high;

  /// Short label displayed inside badges and filter chips.
  String get label => switch (this) {
    RiskLevel.low => 'Low',
    RiskLevel.medium => 'Medium',
    RiskLevel.high => 'High',
  };

  /// Foreground text color from [AppColors] matching the risk tier.
  Color get foregroundColor => switch (this) {
    RiskLevel.low => AppColors.safeGreen,
    RiskLevel.medium => AppColors.warningAmber,
    RiskLevel.high => AppColors.fraudRed,
  };

  /// Soft pill background color from [AppColors] matching the risk tier.
  Color get backgroundColor => switch (this) {
    RiskLevel.low => AppColors.safeGreenSoft,
    RiskLevel.medium => AppColors.warningAmberSoft,
    RiskLevel.high => AppColors.fraudRedSoft,
  };

  /// Explanatory summary displayed on the Transaction Details screen.
  String get summaryMessage => switch (this) {
    RiskLevel.low =>
      'This sample record fits typical patterns in the demo dataset and indicates low estimated risk.',
    RiskLevel.medium =>
      'This sample record differs moderately from typical demo transactions and may need a closer review.',
    RiskLevel.high =>
      'This sample record shows potentially suspicious activity, not proof of fraud. Please review the details carefully.',
  };
}

/// Immutable model representing one transaction record in FraudShield.
class Transaction {
  const Transaction({
    required this.id,
    required this.type,
    required this.amount,
    required this.dateTime,
    required this.riskLevel,
    this.reviewed = false,
    this.explanation,
    this.indicators,
    this.modelName,
    this.riskScore,
  });

  final String id;
  final TransactionType type;
  final double amount;
  final DateTime dateTime;
  final RiskLevel riskLevel;
  final bool reviewed;

  /// Model explanation from the backend; `null` for sample records and list rows.
  final String? explanation;

  /// Warning indicators from the backend; `null` when not loaded.
  final List<String>? indicators;

  /// Name of the model that assessed this record (e.g. `paysim_rf_v1`).
  final String? modelName;

  /// Fraud probability between 0 and 1 from the ML model, when available.
  final double? riskScore;

  /// True when the record carries details fetched from the backend.
  bool get hasModelDetails => explanation != null || indicators != null;

  /// Returns a new [Transaction] with updated fields while keeping the
  /// original instance immutable.
  Transaction copyWith({
    String? id,
    TransactionType? type,
    double? amount,
    DateTime? dateTime,
    RiskLevel? riskLevel,
    bool? reviewed,
    String? explanation,
    List<String>? indicators,
    String? modelName,
    double? riskScore,
  }) {
    return Transaction(
      id: id ?? this.id,
      type: type ?? this.type,
      amount: amount ?? this.amount,
      dateTime: dateTime ?? this.dateTime,
      riskLevel: riskLevel ?? this.riskLevel,
      reviewed: reviewed ?? this.reviewed,
      explanation: explanation ?? this.explanation,
      indicators: indicators ?? this.indicators,
      modelName: modelName ?? this.modelName,
      riskScore: riskScore ?? this.riskScore,
    );
  }
}
