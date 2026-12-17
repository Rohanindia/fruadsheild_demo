import '../../models/risk_assessment.dart';
import '../../models/risk_input.dart';
import '../risk_assessment_service.dart';
import 'api_client.dart';
import 'json_mappers.dart';

/// Sends the Check Risk form to `POST /api/risk/assess`. The backend calls the
/// Python ML service, saves the result, and returns both.
class ApiRiskAssessmentService implements RiskAssessmentService {
  ApiRiskAssessmentService(this._client);

  final ApiClient _client;

  @override
  Future<RiskAssessment> assess(RiskInput input) async {
    final dynamic json = await _client.post(
      '/api/risk/assess',
      body: <String, dynamic>{
        'type': input.type.name,
        'amount': input.amount,
        'hourOfDay': input.hourOfDay,
        'senderBalanceBefore': input.senderBalanceBefore,
      },
    );
    return riskAssessmentFromJson(json as Map<String, dynamic>);
  }
}
