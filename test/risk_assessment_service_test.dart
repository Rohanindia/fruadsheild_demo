import 'package:flutter_test/flutter_test.dart';

import 'package:fraudshield/models/risk_assessment.dart';
import 'package:fraudshield/models/risk_input.dart';
import 'package:fraudshield/models/transaction.dart';
import 'package:fraudshield/services/demo_risk_assessment_service.dart';
import 'package:fraudshield/utils/validators.dart';

void main() {
  group('Check Risk form validators', () {
    test('validateAmount requires a numeric value greater than 0', () {
      expect(validateAmount(''), isNotNull);
      expect(validateAmount('abc'), isNotNull);
      expect(validateAmount('0'), isNotNull);
      expect(validateAmount('-10'), isNotNull);
      expect(validateAmount('250.50'), isNull);
    });

    test('validateHourOfDay requires an integer between 0 and 23', () {
      expect(validateHourOfDay(''), isNotNull);
      expect(validateHourOfDay('12.5'), isNotNull);
      expect(validateHourOfDay('-1'), isNotNull);
      expect(validateHourOfDay('24'), isNotNull);
      expect(validateHourOfDay('0'), isNull);
      expect(validateHourOfDay('23'), isNull);
    });

    test('validateBalance requires a numeric value of 0 or greater', () {
      expect(validateBalance(''), isNotNull);
      expect(validateBalance('xyz'), isNotNull);
      expect(validateBalance('-5'), isNotNull);
      expect(validateBalance('0'), isNull);
      expect(validateBalance('15000'), isNull);
    });
  });

  group('DemoRiskAssessmentService', () {
    const DemoRiskAssessmentService service = DemoRiskAssessmentService(
      simulatedDelay: Duration.zero,
    );

    test('returns low risk for small daytime payment covered by balance', () async {
      final RiskAssessment result = await service.assess(
        const RiskInput(
          type: TransactionType.payment,
          amount: 500,
          hourOfDay: 14,
          senderBalanceBefore: 5000,
        ),
      );

      expect(result.level, RiskLevel.low);
      expect(result.indicators.length, inInclusiveRange(2, 3));
      expect(result.explanation, isNotEmpty);
    });

    test('returns medium risk for moderate amount or heavy balance usage', () async {
      final RiskAssessment result = await service.assess(
        const RiskInput(
          type: TransactionType.payment,
          amount: 12000,
          hourOfDay: 15,
          senderBalanceBefore: 50000,
        ),
      );

      expect(result.level, RiskLevel.medium);
      expect(result.indicators.length, inInclusiveRange(2, 3));
    });

    test('returns high risk for large transfer or cashOut', () async {
      final RiskAssessment result = await service.assess(
        const RiskInput(
          type: TransactionType.transfer,
          amount: 35000,
          hourOfDay: 23,
          senderBalanceBefore: 40000,
        ),
      );

      expect(result.level, RiskLevel.high);
      expect(result.indicators.length, inInclusiveRange(2, 3));
    });
  });
}
