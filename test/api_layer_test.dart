import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:fraudshield/models/risk_assessment.dart';
import 'package:fraudshield/models/risk_input.dart';
import 'package:fraudshield/models/transaction.dart';
import 'package:fraudshield/services/api/api_client.dart';
import 'package:fraudshield/services/api/api_risk_assessment_service.dart';
import 'package:fraudshield/services/api/api_transaction_repository.dart';
import 'package:fraudshield/services/api/json_mappers.dart';
import 'package:fraudshield/services/live_dashboard_service.dart';

ApiClient _client(MockClientHandler handler, {String? token}) {
  final ApiClient client = ApiClient(
    baseUrl: 'http://test.local',
    httpClient: MockClient(handler),
  );
  client.token = token;
  return client;
}

http.Response _json(Object body, [int status = 200]) => http.Response(
  jsonEncode(body),
  status,
  headers: <String, String>{'content-type': 'application/json'},
);

void main() {
  group('ApiClient', () {
    test('sends bearer token and JSON body', () async {
      late http.Request seen;
      final ApiClient client = _client((http.Request request) async {
        seen = request;
        return _json(<String, dynamic>{'ok': true});
      }, token: 'abc.def.ghi');

      final dynamic result = await client.post(
        '/api/x',
        body: <String, dynamic>{'a': 1},
      );

      expect(result, <String, dynamic>{'ok': true});
      expect(seen.headers['Authorization'], 'Bearer abc.def.ghi');
      expect(seen.headers['Content-Type'], startsWith('application/json'));
      expect(jsonDecode(seen.body), <String, dynamic>{'a': 1});
      expect(seen.url.toString(), 'http://test.local/api/x');
    });

    test('turns backend error JSON into ApiException with field errors', () async {
      final ApiClient client = _client(
        (_) async => _json(<String, dynamic>{
          'status': 400,
          'message': 'Validation failed',
          'fieldErrors': <String, String>{'mobile': 'Enter a valid 10-digit mobile number'},
        }, 400),
      );

      await expectLater(
        client.post('/api/auth/register', body: <String, dynamic>{}),
        throwsA(
          isA<ApiException>()
              .having((ApiException e) => e.statusCode, 'statusCode', 400)
              .having(
                (ApiException e) => e.fieldErrors['mobile'],
                'mobile',
                'Enter a valid 10-digit mobile number',
              ),
        ),
      );
    });

    test('503 is reported as prediction service unavailable', () async {
      final ApiClient client = _client(
        (_) async => _json(<String, dynamic>{
          'status': 503,
          'message': 'Risk prediction service is currently unavailable',
        }, 503),
      );
      try {
        await client.post('/api/risk/assess', body: <String, dynamic>{});
        fail('expected ApiException');
      } on ApiException catch (e) {
        expect(e.isPredictionUnavailable, isTrue);
        expect(e.message, 'Risk prediction service is currently unavailable');
      }
    });

    test('401 with a token calls onUnauthorized', () async {
      bool called = false;
      final ApiClient client = _client(
        (_) async => _json(<String, dynamic>{'status': 401}, 401),
        token: 'expired',
      )..onUnauthorized = () => called = true;

      await expectLater(client.get('/api/transactions'), throwsA(isA<ApiException>()));
      expect(called, isTrue);
    });

    test('network failure becomes a readable ApiException', () async {
      final ApiClient client = _client(
        (_) async => throw http.ClientException('Connection refused'),
      );
      await expectLater(
        client.get('/api/health'),
        throwsA(
          isA<ApiException>().having(
            (ApiException e) => e.isNetworkError,
            'isNetworkError',
            isTrue,
          ),
        ),
      );
    });
  });

  group('JSON mappers', () {
    test('maps a transaction detail including model fields', () {
      final Transaction tx = transactionFromJson(<String, dynamic>{
        'id': 'TXN-7',
        'type': 'cashOut',
        'amount': 181.0,
        'dateTime': '2026-12-12T08:20:00Z',
        'riskLevel': 'high',
        'reviewed': false,
        'explanation': 'High risk.',
        'indicators': <String>['Sends the whole balance.'],
        'modelName': 'paysim_rf_v1',
        'riskScore': 0.975,
      });
      expect(tx.type, TransactionType.cashOut);
      expect(tx.riskLevel, RiskLevel.high);
      expect(tx.hasModelDetails, isTrue);
      expect(tx.riskScore, 0.975);
      expect(tx.dateTime.isUtc, isFalse);
    });

    test('list rows without indicators are not treated as detailed', () {
      final Transaction tx = transactionFromJson(<String, dynamic>{
        'id': 'TXN-8',
        'type': 'payment',
        'amount': 10,
        'dateTime': '2026-12-12T08:20:00.123456789Z',
        'riskLevel': 'low',
        'reviewed': true,
      });
      expect(tx.hasModelDetails, isFalse);
      expect(tx.amount, 10.0);
    });

    test('unknown enum values raise FormatException', () {
      expect(() => riskLevelFromApi('critical'), throwsFormatException);
      expect(() => transactionTypeFromApi('crypto'), throwsFormatException);
    });

    test('normalises mobile numbers to the backend format', () {
      expect(normalizeMobileForApi('+91 98765 43210'), '+91 9876543210');
      expect(normalizeMobileForApi('98765-43210'), '9876543210');
    });
  });

  group('API services', () {
    test('risk assessment returns the saved transaction and probability', () async {
      late Map<String, dynamic> sent;
      final ApiClient client = _client((http.Request request) async {
        sent = jsonDecode(request.body) as Map<String, dynamic>;
        return _json(<String, dynamic>{
          'level': 'high',
          'explanation': 'The model scored this transaction as high risk.',
          'indicators': <String>['Sends the whole balance.'],
          'modelName': 'paysim_rf_v1',
          'riskScore': 0.975,
          'evaluatedAt': '2026-12-15T10:00:00Z',
          'transaction': <String, dynamic>{
            'id': 'TXN-42',
            'type': 'cashOut',
            'amount': 181.0,
            'dateTime': '2026-12-15T10:00:00Z',
            'riskLevel': 'high',
            'reviewed': false,
          },
        });
      });

      final RiskAssessment result = await ApiRiskAssessmentService(client).assess(
        const RiskInput(
          type: TransactionType.cashOut,
          amount: 181,
          hourOfDay: 1,
          senderBalanceBefore: 181,
        ),
      );

      expect(sent['type'], 'cashOut');
      expect(sent['hourOfDay'], 1);
      expect(result.level, RiskLevel.high);
      expect(result.probability, 0.975);
      expect(result.isSaved, isTrue);
      expect(result.savedTransaction!.id, 'TXN-42');

      final Transaction added = await ApiTransactionRepository(client)
          .addTransaction(
            const RiskInput(
              type: TransactionType.cashOut,
              amount: 181,
              hourOfDay: 1,
              senderBalanceBefore: 181,
            ),
            result,
          );
      expect(added.id, 'TXN-42');
    });

    test('transaction list is fetched and mapped', () async {
      final ApiClient client = _client(
        (_) async => _json(<String, dynamic>{
          'transactions': <Map<String, dynamic>>[
            <String, dynamic>{
              'id': 'TXN-2',
              'type': 'transfer',
              'amount': 48500.0,
              'dateTime': '2026-12-12T08:20:00Z',
              'riskLevel': 'high',
              'reviewed': false,
            },
          ],
        }),
      );
      final List<Transaction> list = await ApiTransactionRepository(
        client,
      ).fetchTransactions();
      expect(list.single.id, 'TXN-2');
      expect(list.single.type, TransactionType.transfer);
    });
  });

  group('LiveDashboardService', () {
    Transaction tx(RiskLevel level, {bool reviewed = false}) => Transaction(
      id: 'T',
      type: TransactionType.transfer,
      amount: 1,
      dateTime: DateTime(2026),
      riskLevel: level,
      reviewed: reviewed,
    );

    test('score drops for unreviewed alerts and recovers once reviewed', () {
      expect(LiveDashboardService.securityScore(const <Transaction>[]), 100);
      expect(
        LiveDashboardService.securityScore(<Transaction>[
          tx(RiskLevel.high),
          tx(RiskLevel.medium),
          tx(RiskLevel.low),
        ]),
        80,
      );
      expect(
        LiveDashboardService.securityScore(<Transaction>[
          tx(RiskLevel.high, reviewed: true),
        ]),
        100,
      );
      expect(
        LiveDashboardService.securityScore(
          List<Transaction>.generate(10, (_) => tx(RiskLevel.high)),
        ),
        0,
      );
    });

    test('summary counts come from the transactions', () {
      final summary = LiveDashboardService.build(
        userName: 'Priya',
        transactions: <Transaction>[
          tx(RiskLevel.high),
          tx(RiskLevel.low),
          tx(RiskLevel.low),
        ],
      );
      expect(summary.isLive, isTrue);
      expect(summary.transactionsChecked, 3);
      expect(summary.safeTransactions, 2);
      expect(summary.flaggedTransactions, 1);
      expect(summary.scoreRating, 'Strong Protection');
    });
  });
}
