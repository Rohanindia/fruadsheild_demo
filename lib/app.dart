import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'core/app_config.dart';
import 'core/app_mode.dart';
import 'providers/transaction_provider.dart';
import 'providers/user_provider.dart';
import 'screens/auth/splash_screen.dart';
import 'services/admin_service.dart';
import 'services/api/api_auth_service.dart';
import 'services/api/api_client.dart';
import 'services/api/api_risk_assessment_service.dart';
import 'services/api/api_transaction_repository.dart';
import 'services/demo_risk_assessment_service.dart';
import 'services/demo_transaction_repository.dart';
import 'services/risk_assessment_service.dart';
import 'theme/app_theme.dart';

/// Root widget configuring FraudShield's shared providers, theme, and entry screen.
///
/// By default the app talks to the Spring Boot backend at
/// [AppConfig.apiBaseUrl]. Build with `--dart-define=DEMO_MODE=true` (or pass
/// [demoMode]) to use the offline sample data and demo rules instead.
class FraudShieldApp extends StatelessWidget {
  const FraudShieldApp({this.demoMode = AppConfig.demoMode, super.key});

  final bool demoMode;

  @override
  Widget build(BuildContext context) {
    AppMode.isDemo = demoMode;
    if (demoMode) {
      return MultiProvider(
        providers: [
          ChangeNotifierProvider<TransactionProvider>(
            create: (_) {
              final DemoTransactionRepository repository =
                  DemoTransactionRepository();
              return TransactionProvider(
                repository: repository,
                onReset: repository.reset,
              );
            },
          ),
          ChangeNotifierProvider<UserProvider>(
            create: (_) => UserProvider(),
          ),
          Provider<RiskAssessmentService>(
            create: (_) => const DemoRiskAssessmentService(),
          ),
          Provider<AdminService?>(create: (_) => null),
        ],
        child: const _FraudShieldMaterialApp(),
      );
    }

    return Provider<ApiClient>(
      create: (_) => ApiClient(
        baseUrl: AppConfig.apiBaseUrl,
        timeout: AppConfig.requestTimeout,
      ),
      dispose: (_, ApiClient client) => client.close(),
      child: Builder(
        builder: (BuildContext context) {
          final ApiClient client = context.read<ApiClient>();
          return MultiProvider(
            providers: [
              ChangeNotifierProvider<TransactionProvider>(
                // Loaded after login, once there is a token.
                create: (_) => TransactionProvider(
                  repository: ApiTransactionRepository(client),
                  autoLoad: false,
                ),
              ),
              ChangeNotifierProvider<UserProvider>(
                create: (_) =>
                    UserProvider(authService: ApiAuthService(client)),
              ),
              Provider<RiskAssessmentService>(
                create: (_) => ApiRiskAssessmentService(client),
              ),
              Provider<AdminService?>(create: (_) => AdminService(client)),
            ],
            child: const _FraudShieldMaterialApp(),
          );
        },
      ),
    );
  }
}

class _FraudShieldMaterialApp extends StatelessWidget {
  const _FraudShieldMaterialApp();

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'FraudShield',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: const SplashScreen(),
    );
  }
}
