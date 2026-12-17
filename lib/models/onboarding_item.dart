import 'package:material_ui/material_ui.dart';

/// Optional colored badge displayed on an onboarding page (for risk tiers).
class OnboardingBadge {
  const OnboardingBadge({
    required this.label,
    required this.foregroundColor,
    required this.backgroundColor,
  });

  final String label;
  final Color foregroundColor;
  final Color backgroundColor;
}

/// Immutable data model holding the content for a single onboarding page.
class OnboardingItem {
  const OnboardingItem({
    required this.icon,
    required this.title,
    required this.description,
    required this.iconColor,
    required this.iconBackground,
    this.badges = const [],
  });

  final IconData icon;
  final String title;
  final String description;
  final Color iconColor;
  final Color iconBackground;
  final List<OnboardingBadge> badges;
}
