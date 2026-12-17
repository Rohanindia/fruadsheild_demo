import '../models/risk_assessment.dart';
import '../models/risk_input.dart';
import '../models/transaction.dart';
import 'risk_assessment_service.dart';

/// Transparent rule-based demo implementation of [RiskAssessmentService].
class DemoRiskAssessmentService implements RiskAssessmentService {
  const DemoRiskAssessmentService({
    this.simulatedDelay = const Duration(seconds: 1),
  });

  final Duration simulatedDelay;

  @override
  Future<RiskAssessment> assess(RiskInput input) async {
    // TODO: Replace with ApiRiskAssessmentService calling the Spring Boot backend, which calls the Python ML service
    if (simulatedDelay > Duration.zero) {
      await Future<void>.delayed(simulatedDelay);
    }

    final bool isTransferOrCashOut =
        input.type == TransactionType.transfer ||
        input.type == TransactionType.cashOut;
    final bool isLateNight = input.hourOfDay < 6 || input.hourOfDay >= 22;
    final bool exceedsBalance = input.amount > input.senderBalanceBefore;
    final bool drainsMostBalance =
        input.senderBalanceBefore > 0 &&
        input.amount >= input.senderBalanceBefore * 0.8;

    // Rule 1: High risk for large Transfer/Cash Out or large overdraft patterns.
    if ((isTransferOrCashOut && input.amount >= 25000) ||
        (exceedsBalance && input.amount >= 10000)) {
      final List<String> indicators = [
        if (isTransferOrCashOut && input.amount >= 25000)
          'Large ${input.type.label.toLowerCase()} amount exceeds the demo threshold.',
        if (exceedsBalance)
          'Entered amount is greater than the sender balance before transaction.',
        if (isLateNight)
          'Hour (${input.hourOfDay}:00) falls in late-night demo hours.',
        if (!exceedsBalance && !isLateNight)
          'Transfer and cash-out types carry higher review weight in demo rules.',
      ];

      return RiskAssessment(
        level: RiskLevel.high,
        explanation:
            'Demo rules flagged this entry as high risk due to transaction type, amount, or balance variance.',
        indicators: indicators.take(3).toList(),
      );
    }

    // Rule 2: Medium risk for moderate amounts, late-night transfers, or heavy balance usage.
    if (input.amount >= 10000 ||
        (isTransferOrCashOut && isLateNight) ||
        drainsMostBalance ||
        exceedsBalance) {
      final List<String> indicators = [
        if (input.amount >= 10000)
          'Amount is moderately above typical low-risk demo entries.',
        if (drainsMostBalance && !exceedsBalance)
          'Transaction uses 80% or more of the starting balance.',
        if (exceedsBalance)
          'Amount exceeds the entered pre-transaction sender balance.',
        if (isLateNight)
          'Activity at hour ${input.hourOfDay}:00 is outside daytime demo hours.',
      ];
      if (indicators.length < 2) {
        indicators.add(
          '${input.type.label} pattern warrants a routine manual review in demo mode.',
        );
      }

      return RiskAssessment(
        level: RiskLevel.medium,
        explanation:
            'Demo rules marked this entry as medium risk based on amount, timing, or balance ratio.',
        indicators: indicators.take(3).toList(),
      );
    }

    // Rule 3: Low risk when no elevated demo conditions trigger.
    return RiskAssessment(
      level: RiskLevel.low,
      explanation:
          'Demo rules placed this entry in the low-risk tier with no elevated sample triggers.',
      indicators: [
        'Amount is within the baseline demo threshold.',
        if (!isLateNight)
          'Hour (${input.hourOfDay}:00) falls within normal daytime demo hours.',
        if (isLateNight)
          'Small amount keeps risk low despite late-night hour (${input.hourOfDay}:00).',
        'Sender balance covers the entered transaction amount.',
      ],
    );
  }
}
