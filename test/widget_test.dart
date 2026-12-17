import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:fraudshield/app.dart';
import 'package:fraudshield/models/dashboard_summary.dart';
import 'package:fraudshield/models/risk_assessment.dart';
import 'package:fraudshield/models/risk_input.dart';
import 'package:fraudshield/models/transaction.dart';
import 'package:fraudshield/providers/transaction_provider.dart';
import 'package:fraudshield/providers/user_provider.dart';
import 'package:fraudshield/screens/alerts/alerts_screen.dart';
import 'package:fraudshield/screens/analytics/analytics_screen.dart';
import 'package:fraudshield/screens/auth/login_screen.dart';
import 'package:fraudshield/screens/auth/onboarding_screen.dart';
import 'package:fraudshield/screens/auth/registration_screen.dart';
import 'package:fraudshield/screens/auth/splash_screen.dart';
import 'package:fraudshield/screens/dashboard/dashboard_screen.dart';
import 'package:fraudshield/screens/main/main_shell.dart';
import 'package:fraudshield/screens/profile/profile_screen.dart';
import 'package:fraudshield/screens/risk_check/check_risk_screen.dart';
import 'package:fraudshield/screens/risk_check/risk_result_screen.dart';
import 'package:fraudshield/screens/transactions/transaction_details_screen.dart';
import 'package:fraudshield/screens/transactions/transaction_history_screen.dart';
import 'package:fraudshield/services/demo_risk_assessment_service.dart';
import 'package:fraudshield/services/demo_transaction_repository.dart';
import 'package:fraudshield/services/demo_transaction_service.dart';
import 'package:fraudshield/services/risk_assessment_service.dart';
import 'package:fraudshield/services/transaction_repository.dart';
import 'package:fraudshield/theme/app_colors.dart';
import 'package:fraudshield/theme/app_theme.dart';
import 'package:fraudshield/utils/formatters.dart';
import 'package:fraudshield/utils/validators.dart';
import 'package:fraudshield/widgets/brand_shield_logo.dart';

TransactionProvider _createDemoProvider({
  bool failFirstFetch = false,
  Duration delay = Duration.zero,
}) {
  final DemoTransactionRepository repo = DemoTransactionRepository(
    delay: delay,
    failFirstFetch: failFirstFetch,
  );
  return TransactionProvider(
    repository: repo,
    onReset: repo.reset,
  );
}

Widget _wrapWithProvider(
  Widget child, {
  TransactionProvider? provider,
  UserProvider? userProvider,
  RiskAssessmentService? riskService,
}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<TransactionProvider>(
        create: (_) => provider ?? _createDemoProvider(),
      ),
      ChangeNotifierProvider<UserProvider>(
        create: (_) => userProvider ?? UserProvider(),
      ),
      Provider<RiskAssessmentService>(
        create: (_) => riskService ?? const DemoRiskAssessmentService(),
      ),
    ],
    child: MaterialApp(
      theme: AppTheme.lightTheme,
      home: child,
    ),
  );
}

class _StaticEmptyRepository implements TransactionRepository {
  @override
  Future<List<Transaction>> fetchTransactions() async => const [];

  @override
  Future<Transaction> fetchTransaction(String id) async =>
      throw StateError('Empty');

  @override
  Future<Transaction> setReviewed(String id, bool reviewed) async =>
      throw StateError('Empty');

  @override
  Future<Transaction> addTransaction(
    RiskInput input,
    RiskAssessment result,
  ) async => throw StateError('Empty');
}

class _SingleHighRiskRepository implements TransactionRepository {
  @override
  Future<List<Transaction>> fetchTransactions() async => [
    Transaction(
      id: 'TXN-CUSTOM',
      type: TransactionType.transfer,
      amount: 5000,
      dateTime: DateTime(2026, 12, 12),
      riskLevel: RiskLevel.high,
    ),
  ];

  @override
  Future<Transaction> fetchTransaction(String id) async =>
      (await fetchTransactions()).first;

  @override
  Future<Transaction> setReviewed(String id, bool reviewed) async =>
      (await fetchTransactions()).first.copyWith(reviewed: reviewed);

  @override
  Future<Transaction> addTransaction(
    RiskInput input,
    RiskAssessment result,
  ) async => (await fetchTransactions()).first;
}

void main() {
  group('Validators', () {
    test('validateFullName requires at least 2 characters', () {
      expect(validateFullName(''), isNotNull);
      expect(validateFullName('A'), isNotNull);
      expect(validateFullName('Aarav Sharma'), isNull);
    });

    test('validateEmail accepts valid email and rejects invalid inputs', () {
      expect(validateEmail(''), isNotNull);
      expect(validateEmail('not-an-email'), isNotNull);
      expect(validateEmail('student@college.edu'), isNull);
    });

    test('validatePassword requires at least 8 characters', () {
      expect(validatePassword(''), isNotNull);
      expect(validatePassword('1234567'), isNotNull);
      expect(validatePassword('12345678'), isNull);
    });

    test('validateConfirmPassword checks matching password', () {
      expect(validateConfirmPassword('', '12345678'), isNotNull);
      expect(validateConfirmPassword('12345679', '12345678'), isNotNull);
      expect(validateConfirmPassword('12345678', '12345678'), isNull);
    });
  });

  group('Formatters and Transaction enums', () {
    test('formatAmount formats currency with commas and 2 decimals', () {
      expect(formatAmount(450), '₹450.00');
      expect(formatAmount(48500), '₹48,500.00');
      expect(formatAmount(2150.75), '₹2,150.75');
    });

    test('formatTransactionDate formats timestamp clearly', () {
      expect(
        formatTransactionDate(DateTime(2026, 12, 12, 9, 45)),
        '12 Dec 2026, 09:45',
      );
    });

    test('TransactionType and RiskLevel getters return expected labels/colors', () {
      expect(TransactionType.cashOut.label, 'Cash Out');
      expect(TransactionType.payment.icon, Icons.payments_outlined);
      expect(RiskLevel.low.foregroundColor, AppColors.safeGreen);
      expect(RiskLevel.medium.foregroundColor, AppColors.warningAmber);
      expect(RiskLevel.high.foregroundColor, AppColors.fraudRed);
      expect(
        RiskLevel.high.summaryMessage,
        contains('potentially suspicious activity, not proof of fraud'),
      );
      expect(DemoTransactionService.sampleTransactions.length, 15);
    });

    test('Transaction.copyWith updates reviewed while keeping original immutable', () {
      final Transaction original =
          DemoTransactionService.sampleTransactions.first;
      final Transaction updated = original.copyWith(reviewed: true);

      expect(original.reviewed, isFalse);
      expect(updated.reviewed, isTrue);
      expect(updated.id, original.id);
      expect(updated.amount, original.amount);
    });
  });

  testWidgets(
    'SplashScreen renders branding and navigates to OnboardingScreen after 3s',
    (WidgetTester tester) async {
      await tester.pumpWidget(const FraudShieldApp(demoMode: true));

      await tester.pump(const Duration(seconds: 1));

      expect(find.byType(SplashScreen), findsOneWidget);
      expect(find.byIcon(Icons.shield_rounded), findsOneWidget);
      expect(find.text('FraudShield'), findsOneWidget);
      expect(
        find.text('Digital Transaction Fraud & Risk Assessment'),
        findsOneWidget,
      );

      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();

      expect(find.byType(SplashScreen), findsNothing);
      expect(find.byType(OnboardingScreen), findsOneWidget);
      expect(find.text('Check transactions for risk'), findsOneWidget);
    },
  );

  testWidgets(
    'OnboardingScreen steps through 3 pages and navigates to LoginScreen',
    (WidgetTester tester) async {
      await tester.pumpWidget(_wrapWithProvider(const OnboardingScreen()));

      expect(find.text('Check transactions for risk'), findsOneWidget);
      expect(find.text('Skip'), findsOneWidget);
      expect(find.text('Next'), findsOneWidget);
      expect(find.text('Get Started'), findsNothing);

      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();

      expect(find.text('Understand risk scores'), findsOneWidget);
      expect(find.text('Low Risk'), findsOneWidget);
      expect(find.text('Medium Risk'), findsOneWidget);
      expect(find.text('High Risk'), findsOneWidget);

      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();

      expect(find.text('Stay informed'), findsOneWidget);
      expect(find.text('Skip'), findsNothing);
      expect(find.text('Get Started'), findsOneWidget);

      await tester.tap(find.text('Get Started'));
      await tester.pumpAndSettle();

      expect(find.byType(OnboardingScreen), findsNothing);
      expect(find.byType(LoginScreen), findsOneWidget);
      expect(find.text('Welcome Back'), findsOneWidget);
    },
  );

  testWidgets(
    'OnboardingScreen Skip button navigates to LoginScreen',
    (WidgetTester tester) async {
      await tester.pumpWidget(_wrapWithProvider(const OnboardingScreen()));

      await tester.tap(find.text('Skip'));
      await tester.pumpAndSettle();

      expect(find.byType(OnboardingScreen), findsNothing);
      expect(find.byType(LoginScreen), findsOneWidget);
    },
  );

  testWidgets(
    'OnboardingScreen supports swiping between pages',
    (WidgetTester tester) async {
      await tester.pumpWidget(_wrapWithProvider(const OnboardingScreen()));

      expect(find.text('Check transactions for risk'), findsOneWidget);

      await tester.drag(find.byType(PageView), const Offset(-400, 0));
      await tester.pumpAndSettle();

      expect(find.text('Understand risk scores'), findsOneWidget);
    },
  );

  testWidgets(
    'LoginScreen validates email and password before navigating',
    (WidgetTester tester) async {
      await tester.pumpWidget(_wrapWithProvider(const LoginScreen()));

      expect(find.byType(BrandShieldLogo), findsOneWidget);

      await tester.tap(find.text('Login'));
      await tester.pump();

      expect(find.text('Please enter your email address.'), findsOneWidget);
      expect(find.text('Please enter your password.'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Email Address'),
        'bad-email',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Password'),
        '1234',
      );
      await tester.tap(find.text('Login'));
      await tester.pump();

      expect(find.text('Please enter a valid email address.'), findsOneWidget);
      expect(
        find.text('Password must be at least 8 characters long.'),
        findsOneWidget,
      );
      expect(find.byType(LoginScreen), findsOneWidget);
    },
  );

  testWidgets(
    'LoginScreen toggles password visibility and handles Forgot/Create links',
    (WidgetTester tester) async {
      await tester.pumpWidget(_wrapWithProvider(const LoginScreen()));

      final Finder passwordFieldFinder = find.widgetWithText(
        TextFormField,
        'Password',
      );
      EditableText passwordEditable = tester.widget<EditableText>(
        find.descendant(
          of: passwordFieldFinder,
          matching: find.byType(EditableText),
        ),
      );
      expect(passwordEditable.obscureText, isTrue);

      await tester.tap(find.byIcon(Icons.visibility_outlined));
      await tester.pump();

      passwordEditable = tester.widget<EditableText>(
        find.descendant(
          of: passwordFieldFinder,
          matching: find.byType(EditableText),
        ),
      );
      expect(passwordEditable.obscureText, isFalse);

      await tester.tap(find.text('Forgot password?'));
      await tester.pump();
      expect(find.text('Forgot password is coming soon.'), findsOneWidget);

      await tester.tap(find.text('Create account'));
      await tester.pumpAndSettle();
      expect(find.byType(RegistrationScreen), findsOneWidget);
    },
  );

  testWidgets(
    'LoginScreen shows loading indicator then navigates to MainShell',
    (WidgetTester tester) async {
      await tester.pumpWidget(_wrapWithProvider(const LoginScreen()));

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Email Address'),
        'demo@fraudshield.app',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Password'),
        'SecurePass123',
      );

      await tester.tap(find.text('Login'));
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.byType(LoginScreen), findsOneWidget);

      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();

      expect(find.byType(LoginScreen), findsNothing);
      expect(find.byType(MainShell), findsOneWidget);
      expect(find.byType(NavigationBar), findsOneWidget);
    },
  );

  testWidgets(
    'MainShell switches across all 5 tabs and preserves state with IndexedStack',
    (WidgetTester tester) async {
      await tester.pumpWidget(_wrapWithProvider(const MainShell()));
      await tester.pumpAndSettle();

      expect(find.byType(IndexedStack), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('Home'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('Transactions'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('Check Risk'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('Alerts'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('8'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('Profile'),
        ),
        findsOneWidget,
      );

      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('Transactions'),
        ),
      );
      await tester.pump();

      await tester.enterText(find.byType(TextField), 'TXN-1002');
      await tester.pump();

      expect(find.textContaining('1 of 15'), findsOneWidget);

      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('Check Risk'),
        ),
      );
      await tester.pump();
      expect(find.text('Assess Transaction Risk'), findsOneWidget);

      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('Transactions'),
        ),
      );
      await tester.pump();

      expect(find.textContaining('1 of 15'), findsOneWidget);
    },
  );

  testWidgets(
    'MainShell Alerts badge updates automatically and hides when zero',
    (WidgetTester tester) async {
      final TransactionProvider provider = _createDemoProvider();
      await tester.pumpWidget(_wrapWithProvider(const MainShell(), provider: provider));
      await tester.pumpAndSettle();

      final Finder navBar = find.byType(NavigationBar);
      expect(
        find.descendant(of: navBar, matching: find.text('8')),
        findsOneWidget,
      );

      // Mark one alert reviewed through provider -> badge updates to 7.
      await provider.toggleReviewed('TXN-1002');
      await tester.pump();
      expect(
        find.descendant(of: navBar, matching: find.text('7')),
        findsOneWidget,
      );

      // Mark all alerts reviewed -> badge hides completely.
      await provider.markAllAlertsReviewed();
      await tester.pump();
      final Badge badge = tester.widget<Badge>(
        find.descendant(of: navBar, matching: find.byType(Badge)).first,
      );
      expect(badge.isLabelVisible, isFalse);
    },
  );

  testWidgets(
    'AlertsScreen filters, opens details, confirms mark all, and shows empty state',
    (WidgetTester tester) async {
      await tester.pumpWidget(_wrapWithProvider(const AlertsScreen()));
      await tester.pumpAndSettle();

      expect(find.text('Alerts'), findsOneWidget);
      expect(find.text('Sample data'), findsOneWidget);
      expect(find.textContaining('8 shown'), findsOneWidget);
      expect(find.textContaining('Potentially suspicious'), findsWidgets);

      // Tapping an alert opens TransactionDetailsScreen
      await tester.tap(find.textContaining('TXN-1002'));
      await tester.pumpAndSettle();
      expect(find.byType(TransactionDetailsScreen), findsOneWidget);
      expect(find.text('ID: TXN-1002'), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();

      // Open Mark all confirmation dialog and cancel first
      await tester.tap(find.text('Mark all as reviewed'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.textContaining('8 shown'), findsOneWidget);

      // Confirm Mark all as reviewed -> shows All caught up empty state
      await tester.tap(find.text('Mark all as reviewed'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Confirm'));
      await tester.pumpAndSettle();

      expect(find.text('All caught up'), findsOneWidget);
      expect(find.text('Show all alerts'), findsOneWidget);

      // Switching to All shows all 8 reviewed alerts
      await tester.tap(find.widgetWithText(ChoiceChip, 'All'));
      await tester.pump();
      expect(find.textContaining('8 shown'), findsOneWidget);
      expect(find.text('Reviewed'), findsWidgets);
    },
  );

  testWidgets(
    'CheckRiskScreen shows validation errors for missing and invalid inputs',
    (WidgetTester tester) async {
      await tester.pumpWidget(_wrapWithProvider(const CheckRiskScreen()));

      expect(
        find.text('Fields are provisional and will be finalised after model training'),
        findsOneWidget,
      );

      await tester.ensureVisible(find.text('Analyse'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Analyse'));
      await tester.pump();

      expect(find.text('Please select a transaction type.'), findsOneWidget);
      expect(find.text('Please enter an amount.'), findsOneWidget);
      expect(find.text('Please enter the hour of day (0-23).'), findsOneWidget);
      expect(find.text('Please enter the sender balance.'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Amount'),
        '0',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Hour of Day (0-23)'),
        '25',
      );
      await tester.ensureVisible(find.text('Analyse'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Analyse'));
      await tester.pump();

      expect(find.text('Amount must be greater than 0.'), findsOneWidget);
      expect(find.text('Hour must be between 0 and 23.'), findsOneWidget);
      expect(find.byType(CheckRiskScreen), findsOneWidget);
    },
  );

  testWidgets(
    'CheckRiskScreen analyses, saves to history as TXN-2001, and clears form',
    (WidgetTester tester) async {
      final TransactionProvider provider = _createDemoProvider();
      await tester.pumpWidget(
        _wrapWithProvider(const CheckRiskScreen(), provider: provider),
      );
      await tester.pumpAndSettle();

      // Select Transfer from dropdown
      await tester.tap(find.byType(DropdownButtonFormField<TransactionType>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Transfer').last);
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Amount'),
        '35000',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Hour of Day (0-23)'),
        '23',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Sender Balance Before Transaction'),
        '40000',
      );

      await tester.ensureVisible(find.text('Analyse'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Analyse'));
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();

      expect(find.byType(RiskResultScreen), findsOneWidget);
      expect(find.text('High Risk'), findsOneWidget);
      expect(
        find.text('Demo estimate. Not the machine-learning model.'),
        findsWidgets,
      );
      expect(
        find.text(
          'A high-risk result indicates potentially suspicious activity. It does not prove fraud.',
        ),
        findsOneWidget,
      );
      expect(find.textContaining('%'), findsNothing);

      // Save to history
      await tester.ensureVisible(find.text('Save to history'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save to history'));
      await tester.pumpAndSettle();

      expect(find.text('Saved TXN-2001 to history'), findsOneWidget);
      expect(provider.findById('TXN-2001')?.amount, 35000);

      // Let the 4-second SnackBar timer fire and exit animation finish.
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();

      // Return via Check another -> form was cleared
      await tester.ensureVisible(find.text('Check another'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Check another'));
      await tester.pumpAndSettle();

      expect(find.byType(CheckRiskScreen), findsOneWidget);
      final TextFormField amountField = tester.widget<TextFormField>(
        find.widgetWithText(TextFormField, 'Amount'),
      );
      expect(amountField.controller?.text, isEmpty);
    },
  );

  for (final RiskLevel level in RiskLevel.values) {
    testWidgets(
      'RiskResultScreen displays ${level.label} Risk level and demo labels cleanly',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          _wrapWithProvider(
            RiskResultScreen(
              input: const RiskInput(
                type: TransactionType.payment,
                amount: 1500,
                hourOfDay: 14,
                senderBalanceBefore: 10000,
              ),
              assessment: RiskAssessment(
                level: level,
                explanation: 'Sample ${level.label} explanation.',
                indicators: const ['Indicator A', 'Indicator B'],
              ),
            ),
          ),
        );

        expect(find.text('${level.label} Risk'), findsOneWidget);
        expect(find.text('Sample ${level.label} explanation.'), findsOneWidget);
        expect(
          find.text('Demo estimate. Not the machine-learning model.'),
          findsWidgets,
        );
        expect(
          find.text(
            'A high-risk result indicates potentially suspicious activity. It does not prove fraud.',
          ),
          findsOneWidget,
        );
        expect(find.textContaining('%'), findsNothing);
      },
    );
  }

  testWidgets(
    'TransactionHistoryScreen filters, opens details, and persists reviewed state',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        _wrapWithProvider(const TransactionHistoryScreen()),
      );
      await tester.pumpAndSettle();

      expect(find.text('Sample data'), findsOneWidget);
      expect(find.textContaining('15 of 15'), findsOneWidget);
      expect(find.text('Reviewed'), findsNothing);

      // Filter by High risk chip
      await tester.tap(find.widgetWithText(ChoiceChip, 'High'));
      await tester.pump();
      expect(find.textContaining('4 of 15'), findsOneWidget);

      // Search for specific ID
      await tester.enterText(find.byType(TextField), 'TXN-1006');
      await tester.pump();
      expect(find.textContaining('1 of 15'), findsOneWidget);

      // Tap the matching row -> TransactionDetailsScreen
      await tester.tap(find.text('Cash Out'));
      await tester.pumpAndSettle();

      expect(find.byType(TransactionDetailsScreen), findsOneWidget);
      expect(find.text('ID: TXN-1006'), findsOneWidget);

      // Mark as reviewed on details screen
      await tester.ensureVisible(find.text('Mark as reviewed'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Mark as reviewed'));
      await tester.pump();
      expect(find.text('Reviewed'), findsOneWidget);

      // Go back to TransactionHistoryScreen: row now shows Reviewed badge!
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Reviewed'), findsOneWidget);

      // Reopen TXN-1006: Reviewed state persisted!
      await tester.tap(find.text('Cash Out'));
      await tester.pumpAndSettle();
      expect(find.text('Reviewed'), findsOneWidget);
      expect(find.text('Unmark as reviewed'), findsOneWidget);

      // Return and trigger empty state
      await tester.pageBack();
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'NO-SUCH-TXN');
      await tester.pump();

      expect(find.text('No matching transactions'), findsOneWidget);
      expect(find.text('Reset filters'), findsOneWidget);

      await tester.tap(find.text('Reset filters'));
      await tester.pump();
      expect(find.textContaining('15 of 15'), findsOneWidget);
    },
  );

  testWidgets(
    'TransactionDetailsScreen shows summary, copies ID, and toggles reviewed state',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        _wrapWithProvider(
          const TransactionDetailsScreen(transactionId: 'TXN-1002'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Transfer'), findsOneWidget);
      expect(find.text('ID: TXN-1002'), findsOneWidget);
      expect(find.text('₹48,500.00'), findsOneWidget);
      expect(find.text('High'), findsOneWidget);
      expect(find.text('Risk summary'), findsOneWidget);
      expect(
        find.textContaining('potentially suspicious activity, not proof of fraud'),
        findsOneWidget,
      );
      expect(find.text('Warning indicators'), findsOneWidget);
      expect(
        find.text('Sample indicators, not real model output'),
        findsOneWidget,
      );
      expect(find.text('Pending review'), findsOneWidget);

      String? copiedText;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (MethodCall methodCall) async {
          if (methodCall.method == 'Clipboard.setData') {
            final Map<Object?, Object?> args =
                methodCall.arguments as Map<Object?, Object?>;
            copiedText = args['text'] as String?;
          }
          return null;
        },
      );
      addTearDown(() {
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        );
      });

      await tester.tap(find.byIcon(Icons.copy_rounded));
      await tester.pumpAndSettle();
      expect(copiedText, 'TXN-1002');
      expect(find.text('Copied TXN-1002 to clipboard'), findsOneWidget);

      await tester.ensureVisible(find.text('Mark as reviewed'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Mark as reviewed'));
      await tester.pump();

      expect(find.text('Reviewed'), findsOneWidget);
      expect(find.text('Unmark as reviewed'), findsOneWidget);

      await tester.tap(find.text('Unmark as reviewed'));
      await tester.pump();

      expect(find.text('Pending review'), findsOneWidget);
      expect(find.text('Mark as reviewed'), findsOneWidget);
    },
  );

  testWidgets(
    'RegistrationScreen validates inputs and mismatched passwords',
    (WidgetTester tester) async {
      await tester.pumpWidget(_wrapWithProvider(const RegistrationScreen()));

      expect(find.byType(BrandShieldLogo), findsOneWidget);

      await tester.tap(find.text('Create Account'));
      await tester.pump();

      expect(find.text('Please enter your full name.'), findsOneWidget);
      expect(find.text('Please enter your email address.'), findsOneWidget);
      expect(find.text('Please enter your password.'), findsOneWidget);
      expect(find.text('Please confirm your password.'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Full Name'),
        'Aarav Sharma',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Email Address'),
        'aarav@example.com',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Password'),
        'SecurePass123',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Confirm Password'),
        'DifferentPass123',
      );

      await tester.ensureVisible(find.text('Create Account'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Create Account'));
      await tester.pump();

      expect(find.text('Passwords do not match.'), findsOneWidget);
      expect(find.byType(RegistrationScreen), findsOneWidget);
    },
  );

  testWidgets(
    'RegistrationScreen submits, navigates to LoginScreen, and shows demo SnackBar',
    (WidgetTester tester) async {
      await tester.pumpWidget(_wrapWithProvider(const RegistrationScreen()));

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Full Name'),
        'Aarav Sharma',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Email Address'),
        'aarav@example.com',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Password'),
        'SecurePass123',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Confirm Password'),
        'SecurePass123',
      );

      await tester.ensureVisible(find.text('Create Account'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Create Account'));
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.byType(RegistrationScreen), findsOneWidget);

      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();

      expect(find.byType(RegistrationScreen), findsNothing);
      expect(find.byType(LoginScreen), findsOneWidget);
      expect(find.text('Account created (demo)'), findsOneWidget);
    },
  );

  testWidgets(
    'DashboardScreen renders security score and suspicious count from provider',
    (WidgetTester tester) async {
      await tester.pumpWidget(_wrapWithProvider(const DashboardScreen()));
      await tester.pumpAndSettle();

      expect(find.text('FraudShield'), findsOneWidget);
      expect(find.text('Welcome to FraudShield!'), findsOneWidget);
      expect(find.text('Your Security Score'), findsOneWidget);
      expect(find.text('Sample data'), findsOneWidget);
      expect(find.text('92'), findsOneWidget);
      expect(find.text('/ 100'), findsOneWidget);
      expect(find.text('92 / 100'), findsOneWidget);
      expect(find.text('92%'), findsNothing);
      expect(find.text('Strong Protection'), findsOneWidget);
      expect(find.text('Activity Snapshot'), findsOneWidget);
      expect(find.text('Suspicious'), findsOneWidget);
      expect(find.text('4'), findsOneWidget);
      expect(find.text('High-risk sample data'), findsOneWidget);
      expect(find.text('Protection Status'), findsOneWidget);
    },
  );

  testWidgets('DashboardScreen clamps out-of-range score safely', (
    WidgetTester tester,
  ) async {
    const DashboardSummary customSummary = DashboardSummary(
      userName: 'Test User',
      securityScore: 145,
      scoreRating: 'Maximum Protection',
      transactionsChecked: 10,
      safeTransactions: 10,
      flaggedTransactions: 0,
      isRuleGuardActive: false,
      indicators: [],
    );

    final TransactionProvider customProvider = TransactionProvider(
      repository: _SingleHighRiskRepository(),
    );

    await tester.pumpWidget(
      _wrapWithProvider(
        const DashboardScreen(summary: customSummary),
        provider: customProvider,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('100'), findsOneWidget);
    expect(find.text('100 / 100'), findsOneWidget);
    expect(find.text('100%'), findsNothing);
    expect(find.text('1'), findsOneWidget);
    expect(find.text('Paused'), findsOneWidget);
    expect(find.text('No security indicators available yet.'), findsOneWidget);
  });

  testWidgets('Tapping notifications button on Dashboard shows preview feedback', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_wrapWithProvider(const DashboardScreen()));

    await tester.tap(find.byIcon(Icons.notifications_none_rounded));
    await tester.pump();

    expect(
      find.text(
        'Fraud Alerts screen will be added in an upcoming feature step.',
      ),
      findsOneWidget,
    );
  });

  testWidgets(
    'ProfileScreen edits profile via bottom sheet and toggles notifications',
    (WidgetTester tester) async {
      final UserProvider userProvider = UserProvider();
      await tester.pumpWidget(
        _wrapWithProvider(const ProfileScreen(), userProvider: userProvider),
      );

      expect(find.text('AS'), findsOneWidget);
      expect(find.text('Aarav Sharma'), findsOneWidget);
      expect(find.text('aarav.sharma@fraudshield.demo'), findsOneWidget);
      expect(find.text('+91 9876543210'), findsOneWidget);

      await tester.tap(find.text('Edit profile'));
      await tester.pumpAndSettle();

      expect(find.text('Edit Profile'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Full Name'),
        'A',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Mobile Number'),
        '123',
      );
      await tester.tap(find.text('Save'));
      await tester.pump();

      expect(
        find.text('Name must be at least 2 characters long.'),
        findsOneWidget,
      );
      expect(
        find.text('Please enter a valid mobile number (10-13 digits).'),
        findsOneWidget,
      );

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Full Name'),
        'Priya Nair',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Mobile Number'),
        '+91 9123456789',
      );
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(find.text('Priya Nair'), findsOneWidget);
      expect(find.text('PN'), findsOneWidget);
      expect(find.text('+91 9123456789'), findsOneWidget);

      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('High-risk alerts'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('High-risk alerts'));
      await tester.pump();
      expect(userProvider.profile.highRiskAlerts, isFalse);

      await tester.ensureVisible(find.text('Weekly summary'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Weekly summary'));
      await tester.pump();
      expect(userProvider.profile.weeklySummary, isTrue);

      await tester.ensureVisible(find.text('About FraudShield'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('About FraudShield'));
      await tester.pumpAndSettle();
      expect(find.text('Version 1.0.0 (Demo)'), findsOneWidget);
      expect(
        find.textContaining('does not connect to real bank or UPI accounts'),
        findsOneWidget,
      );
      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();
    },
  );

  testWidgets(
    'ProfileScreen logout resets providers and clears back stack to LoginScreen',
    (WidgetTester tester) async {
      final TransactionProvider txProvider = _createDemoProvider();
      final UserProvider userProvider = UserProvider();

      await tester.pumpWidget(
        _wrapWithProvider(
          Builder(
            builder: (BuildContext context) {
              return Scaffold(
                body: Center(
                  child: FilledButton(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const MainShell(),
                        ),
                      );
                    },
                    child: const Text('Open Shell'),
                  ),
                ),
              );
            },
          ),
          provider: txProvider,
          userProvider: userProvider,
        ),
      );
      await tester.pumpAndSettle();

      await txProvider.toggleReviewed('TXN-1002');
      userProvider.updateProfile(name: 'Priya Nair', mobile: '9123456789');

      await tester.tap(find.text('Open Shell'));
      await tester.pumpAndSettle();

      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('Profile'),
        ),
      );
      await tester.pump();

      await tester.ensureVisible(find.text('Logout'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Logout'));
      await tester.pumpAndSettle();

      expect(find.text('Logout from FraudShield?'), findsOneWidget);

      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('Logout'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(LoginScreen), findsOneWidget);
      final NavigatorState navigator = tester.state<NavigatorState>(
        find.byType(Navigator),
      );
      expect(navigator.canPop(), isFalse);

      expect(txProvider.findById('TXN-1002')?.reviewed, isFalse);
      expect(userProvider.profile.name, 'Aarav Sharma');
    },
  );

  testWidgets(
    'DashboardScreen navigates to AnalyticsScreen when tapping View analytics',
    (WidgetTester tester) async {
      await tester.pumpWidget(_wrapWithProvider(const DashboardScreen()));

      await tester.ensureVisible(find.text('View analytics'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('View analytics'));
      await tester.pumpAndSettle();

      expect(find.byType(AnalyticsScreen), findsOneWidget);
      expect(find.text('Analytics'), findsOneWidget);
    },
  );

  testWidgets(
    'AnalyticsScreen renders tiles, charts, updates live, and copies report',
    (WidgetTester tester) async {
      final TransactionProvider provider = _createDemoProvider();
      await tester.pumpWidget(
        _wrapWithProvider(const AnalyticsScreen(), provider: provider),
      );
      await tester.pumpAndSettle();

      expect(find.text('Sample data'), findsWidgets);
      expect(find.text('Total Analysed'), findsOneWidget);
      expect(find.text('15'), findsNWidgets(2));
      expect(find.text('High-Risk'), findsOneWidget);
      expect(find.text('Medium-Risk'), findsOneWidget);
      expect(find.text('Reviewed'), findsOneWidget);
      expect(find.text('0%'), findsOneWidget);

      expect(find.byType(PieChart), findsOneWidget);
      expect(find.byType(BarChart), findsOneWidget);
      expect(find.text('High risk'), findsOneWidget);
      expect(find.text('Medium risk'), findsOneWidget);
      expect(find.text('Low risk'), findsOneWidget);

      expect(
        find.text(
          'Precision, recall, F1-score and false-positive rate will appear here after the models are evaluated on the frozen test set.',
        ),
        findsOneWidget,
      );

      // Adding a transaction updates tiles and report dynamically.
      await provider.addTransaction(
        const RiskInput(
          type: TransactionType.transfer,
          amount: 30000,
          hourOfDay: 12,
          senderBalanceBefore: 50000,
        ),
        const RiskAssessment(
          level: RiskLevel.high,
          explanation: 'Test high',
          indicators: ['Indicator 1', 'Indicator 2'],
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('16'), findsNWidgets(2));

      // Mock platform clipboard channel and tap Copy report.
      String? copiedReport;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (MethodCall methodCall) async {
          if (methodCall.method == 'Clipboard.setData') {
            final Map<Object?, Object?> args =
                methodCall.arguments as Map<Object?, Object?>;
            copiedReport = args['text'] as String?;
          }
          return null;
        },
      );
      addTearDown(() {
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        );
      });

      await tester.ensureVisible(find.text('Copy report'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Copy report'));
      await tester.pumpAndSettle();

      expect(copiedReport, contains('Total analysed (sample data): 16'));
      expect(
        find.text('Copied report summary to clipboard'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'AnalyticsScreen shows empty state when there are no transactions',
    (WidgetTester tester) async {
      final TransactionProvider emptyProvider = TransactionProvider(
        repository: _StaticEmptyRepository(),
      );

      await tester.pumpWidget(
        _wrapWithProvider(const AnalyticsScreen(), provider: emptyProvider),
      );
      await tester.pumpAndSettle();

      expect(find.text('No transactions to analyse'), findsOneWidget);
      expect(find.byType(PieChart), findsNothing);
      expect(find.byType(BarChart), findsNothing);
    },
  );

  testWidgets(
    'TransactionHistoryScreen shows loading spinner then error card and Retry recovers',
    (WidgetTester tester) async {
      final TransactionProvider provider = _createDemoProvider(
        failFirstFetch: true,
        delay: const Duration(milliseconds: 500),
      );

      await tester.pumpWidget(
        _wrapWithProvider(
          const TransactionHistoryScreen(),
          provider: provider,
        ),
      );

      // Initially loading (500ms delay).
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('Loading transactions...'), findsOneWidget);

      // Advance past 500ms -> failFirstFetch triggers error card with Retry button.
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();

      expect(find.text('Could not load transactions'), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);

      // Tap Retry -> loading again, then loads all 15 sample transactions.
      await tester.tap(find.text('Retry'));
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();

      expect(find.text('Could not load transactions'), findsNothing);
      expect(find.textContaining('15 of 15'), findsOneWidget);
    },
  );
}
