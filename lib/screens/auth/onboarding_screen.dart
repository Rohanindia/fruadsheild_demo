import 'package:material_ui/material_ui.dart';

import '../../models/onboarding_item.dart';
import '../../theme/app_colors.dart';
import '../../widgets/onboarding_page.dart';
import '../../widgets/page_indicator.dart';
import 'login_screen.dart';

/// Screen 2: Onboarding.
///
/// Introduces FraudShield's transaction risk workflow across 3 swipeable pages
/// before navigating to the Login flow.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  // Drives programmatic scrolling (when tapping "Next") and tracks page scroll.
  late final PageController _pageController;

  // Keeps track of which page (0, 1, or 2) is currently visible.
  int _currentPage = 0;

  static const List<OnboardingItem> _items = [
    OnboardingItem(
      icon: Icons.fact_check_outlined,
      title: 'Check transactions for risk',
      description:
          'Submit or review uploaded, historical, or simulated transaction records to inspect their estimated risk level.',
      iconColor: AppColors.navyPrimary,
      iconBackground: AppColors.infoBlueSoft,
    ),
    OnboardingItem(
      icon: Icons.speed_rounded,
      title: 'Understand risk scores',
      description:
          'Each reviewed record is categorized into Low, Medium, or High risk using green, amber, and red indicators so unusual patterns stand out clearly.',
      iconColor: AppColors.warningAmber,
      iconBackground: AppColors.warningAmberSoft,
      badges: [
        OnboardingBadge(
          label: 'Low Risk',
          foregroundColor: AppColors.safeGreen,
          backgroundColor: AppColors.safeGreenSoft,
        ),
        OnboardingBadge(
          label: 'Medium Risk',
          foregroundColor: AppColors.warningAmber,
          backgroundColor: AppColors.warningAmberSoft,
        ),
        OnboardingBadge(
          label: 'High Risk',
          foregroundColor: AppColors.fraudRed,
          backgroundColor: AppColors.fraudRedSoft,
        ),
      ],
    ),
    OnboardingItem(
      icon: Icons.notifications_active_outlined,
      title: 'Stay informed',
      description:
          'Get clear alerts about suspicious transactions in your uploaded or simulated records so you can review flagged details easily.',
      iconColor: AppColors.fraudRed,
      iconBackground: AppColors.fraudRedSoft,
    ),
  ];

  bool get _isLastPage => _currentPage == _items.length - 1;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
  }

  @override
  void dispose() {
    // Always dispose controllers to release scroll listeners and native resources.
    _pageController.dispose();
    super.dispose();
  }

  void _goToLoginScreen() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (BuildContext context) => const LoginScreen(),
      ),
    );
  }

  void _handlePrimaryButtonPressed() {
    if (_isLastPage) {
      _goToLoginScreen();
      return;
    }

    _pageController.nextPage(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.subtleBlueBackground,
      body: SafeArea(
        child: Column(
          children: [
            // Fixed-height top bar so hiding "Skip" on page 3 does not shift layout.
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: SizedBox(
                height: 48,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    if (!_isLastPage)
                      TextButton(
                        onPressed: _goToLoginScreen,
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.navyPrimary,
                        ),
                        child: const Text(
                          'Skip',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                itemCount: _items.length,
                onPageChanged: (int index) {
                  setState(() {
                    _currentPage = index;
                  });
                },
                itemBuilder: (BuildContext context, int index) {
                  return OnboardingPage(item: _items[index]);
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 28),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Column(
                  children: [
                    PageIndicator(
                      itemCount: _items.length,
                      currentIndex: _currentPage,
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: FilledButton(
                        onPressed: _handlePrimaryButtonPressed,
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.navyPrimary,
                          foregroundColor: AppColors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: Text(
                          _isLastPage ? 'Get Started' : 'Next',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
