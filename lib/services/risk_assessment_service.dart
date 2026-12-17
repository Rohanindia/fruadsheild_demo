import '../models/risk_assessment.dart';
import '../models/risk_input.dart';

/// Abstract interface for evaluating transaction risk.
///
/// UI screens depend only on [RiskAssessmentService] so the demo rule engine
/// can be swapped for a Spring Boot + Python ML implementation later without
/// changing screen code.
abstract class RiskAssessmentService {
  Future<RiskAssessment> assess(RiskInput input);
}
