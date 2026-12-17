import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// Reusable settings row with a tinted leading icon, title, optional subtitle,
/// and trailing chevron.
class SettingsActionTile extends StatelessWidget {
  const SettingsActionTile({
    required this.title,
    required this.icon,
    required this.onTap,
    this.subtitle,
    this.accentColor = AppColors.navyPrimary,
    this.accentBackground = AppColors.infoBlueSoft,
    super.key,
  });

  final String title;
  final String? subtitle;
  final IconData icon;
  final VoidCallback onTap;
  final Color accentColor;
  final Color accentBackground;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      leading: Container(
        padding: const EdgeInsets.all(9),
        decoration: BoxDecoration(
          color: accentBackground,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, size: 20, color: accentColor),
      ),
      title: Text(
        title,
        style: const TextStyle(
          color: AppColors.textPrimary,
          fontSize: 15,
          fontWeight: FontWeight.w600,
        ),
      ),
      subtitle: subtitle != null
          ? Text(
              subtitle!,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12,
              ),
            )
          : null,
      trailing: const Icon(
        Icons.chevron_right_rounded,
        color: AppColors.textSecondary,
      ),
    );
  }
}
