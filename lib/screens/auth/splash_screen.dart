import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../providers/transaction_provider.dart';
import '../../providers/user_provider.dart';
import '../../theme/app_colors.dart';
import '../../widgets/brand_shield_logo.dart';
import '../main/main_shell.dart';
import 'onboarding_screen.dart';

/// Screen 1: Splash Screen.
///
/// Displays the FraudShield shield logo, title, and tagline with a fade and
/// scale entrance animation, then navigates to the next screen after ~3 seconds.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animationController;
  late final Animation<double> _fadeAnimation;
  late final Animation<double> _scaleAnimation;
  Timer? _navigationTimer;

  @override
  void initState() {
    super.initState();

    // Controls how long the entrance fade + scale animation runs.
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );

    // Smoothly animates opacity from 0.0 (invisible) to 1.0 (fully visible).
    _fadeAnimation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeOut,
    );

    // Smoothly scales the logo and text from 85% size up to 100% size.
    _scaleAnimation = Tween<double>(begin: 0.85, end: 1.0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: Curves.easeOutBack,
      ),
    );

    // Start the entrance animation as soon as the screen opens.
    _animationController.forward();

    // Wait about 3 seconds, then replace SplashScreen with the next screen.
    _navigationTimer = Timer(
      const Duration(seconds: 3),
      _navigateToNextScreen,
    );
  }

  Future<void> _navigateToNextScreen() async {
    // Always verify the widget is still in the widget tree before using context.
    if (!mounted) {
      return;
    }

    // With the backend connected, skip onboarding and login when a saved
    // session token is still valid.
    final UserProvider userProvider = context.read<UserProvider>();
    if (!userProvider.isDemo) {
      final TransactionProvider txProvider = context.read<TransactionProvider>();
      final bool restored = await userProvider.restoreSession();
      if (!mounted) {
        return;
      }
      if (restored) {
        txProvider.loadTransactions();
        Navigator.of(context).pushReplacement(
          MaterialPageRoute<void>(
            builder: (BuildContext context) => const MainShell(),
          ),
        );
        return;
      }
    }

    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (BuildContext context) => const OnboardingScreen(),
      ),
    );
  }

  @override
  void dispose() {
    // Cancel pending timers and release animation resources to prevent leaks.
    _navigationTimer?.cancel();
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.navyPrimary,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
          child: Column(
            children: [
              const Spacer(),
              FadeTransition(
                opacity: _fadeAnimation,
                child: ScaleTransition(
                  scale: _scaleAnimation,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: const [
                      BrandShieldLogo(),
                      SizedBox(height: 24),
                      Text(
                        'FraudShield',
                        style: TextStyle(
                          color: AppColors.textOnNavy,
                          fontSize: 32,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.5,
                        ),
                      ),
                      SizedBox(height: 10),
                      Text(
                        'Digital Transaction Fraud & Risk Assessment',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AppColors.textOnNavyMuted,
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const Spacer(),
              const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: AppColors.textOnNavyMuted,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Securing your workspace...',
                style: TextStyle(
                  color: AppColors.textOnNavyMuted,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
