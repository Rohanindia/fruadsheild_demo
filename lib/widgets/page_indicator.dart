import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// Animated dot indicator showing which onboarding page is currently active.
class PageIndicator extends StatelessWidget {
  const PageIndicator({
    required this.itemCount,
    required this.currentIndex,
    super.key,
  });

  final int itemCount;
  final int currentIndex;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List<Widget>.generate(itemCount, (int index) {
        final bool isActive = index == currentIndex;

        return AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeInOut,
          margin: const EdgeInsets.symmetric(horizontal: 4),
          width: isActive ? 28 : 8,
          height: 8,
          decoration: BoxDecoration(
            color: isActive ? AppColors.navyPrimary : AppColors.borderSubtle,
            borderRadius: BorderRadius.circular(999),
          ),
        );
      }),
    );
  }
}
