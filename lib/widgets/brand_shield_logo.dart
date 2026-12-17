import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// Reusable FraudShield emblem widget displayed on splash and auth screens.
class BrandShieldLogo extends StatelessWidget {
  const BrandShieldLogo({
    this.size = 96,
    this.iconSize = 52,
    super.key,
  });

  final double size;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.navySecondary,
        borderRadius: BorderRadius.circular(size * 0.28),
        border: Border.all(
          color: AppColors.white.withValues(alpha: 0.22),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.navyPrimary.withValues(alpha: 0.35),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Icon(
        Icons.shield_rounded,
        size: iconSize,
        color: AppColors.white,
      ),
    );
  }
}
