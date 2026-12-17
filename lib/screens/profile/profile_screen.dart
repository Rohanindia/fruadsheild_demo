import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/app_mode.dart';
import '../../models/user_profile.dart';
import '../../providers/transaction_provider.dart';
import '../../providers/user_provider.dart';
import '../../theme/app_colors.dart';
import '../../widgets/edit_profile_sheet.dart';
import '../../widgets/settings_action_tile.dart';
import '../../widgets/settings_section_card.dart';
import '../auth/login_screen.dart';

/// Profile and Settings tab backed by [UserProvider].
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  void _showSnackBar(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  Future<void> _openEditProfileSheet(
    BuildContext context,
    UserProfile profile,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (BuildContext sheetContext) {
        return EditProfileSheet(
          initialName: profile.name,
          initialMobile: profile.mobile,
        );
      },
    );
  }

  Future<void> _showAboutDialog(BuildContext context) async {
    await showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          backgroundColor: AppColors.white,
          title: const Text(
            'About FraudShield',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          content: const Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Version 1.0.0 (Demo)',
                style: TextStyle(
                  color: AppColors.navyPrimary,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              SizedBox(height: 10),
              Text(
                'FraudShield analyses uploaded, historical, or simulated transactions for educational risk assessment. It does not connect to real bank or UPI accounts and does not block payments.',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 14,
                  height: 1.45,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.navyPrimary,
              ),
              child: const Text(
                'Close',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _confirmLogout(BuildContext context) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          backgroundColor: AppColors.white,
          title: const Text(
            'Logout from FraudShield?',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          content: Text(
            AppMode.pick(
              'This will reset your demo profile and transaction session data and return to the Login screen.',
              'You will be signed out on this device and returned to the Login screen.',
            ),
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 14,
              height: 1.4,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.textSecondary,
              ),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.fraudRed,
                foregroundColor: AppColors.white,
              ),
              child: const Text('Logout'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !context.mounted) {
      return;
    }

    final TransactionProvider txProvider = context.read<TransactionProvider>();
    final UserProvider userProvider = context.read<UserProvider>();
    final NavigatorState navigator = Navigator.of(context);

    if (userProvider.isDemo) {
      await txProvider.reset();
      userProvider.reset();
    } else {
      // Clears the saved token; the next user must sign in again.
      await userProvider.logout();
      txProvider.clear();
    }

    if (!context.mounted) {
      return;
    }

    navigator.pushAndRemoveUntil(
      MaterialPageRoute<void>(
        builder: (BuildContext context) => const LoginScreen(),
      ),
      (Route<dynamic> route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final UserProfile profile = context.watch<UserProvider>().profile;

    return Scaffold(
      backgroundColor: AppColors.subtleBlueBackground,
      appBar: AppBar(
        title: const Text('Profile & Settings'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _ProfileHeaderCard(
                    profile: profile,
                    onEditPressed: () =>
                        _openEditProfileSheet(context, profile),
                  ),
                  const SizedBox(height: 24),
                  SettingsSectionCard(
                    title: 'Notifications',
                    subtitle: 'UI preferences only (no push notifications)',
                    children: [
                      _PreferenceSwitchTile(
                        title: 'High-risk alerts',
                        subtitle: AppMode.pick(
                          'Show alerts for high-risk sample activity',
                          'Show alerts for high-risk activity',
                        ),
                        value: profile.highRiskAlerts,
                        onChanged: (bool value) =>
                            context.read<UserProvider>().setHighRiskAlerts(
                              value,
                            ),
                      ),
                      _PreferenceSwitchTile(
                        title: 'Medium-risk alerts',
                        subtitle: 'Include medium-risk records in preferences',
                        value: profile.mediumRiskAlerts,
                        onChanged: (bool value) =>
                            context.read<UserProvider>().setMediumRiskAlerts(
                              value,
                            ),
                      ),
                      _PreferenceSwitchTile(
                        title: 'Weekly summary',
                        subtitle: 'Digest preference for future backend phase',
                        value: profile.weeklySummary,
                        onChanged: (bool value) =>
                            context.read<UserProvider>().setWeeklySummary(
                              value,
                            ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  SettingsSectionCard(
                    title: 'Security',
                    children: [
                      SettingsActionTile(
                        title: 'Change password',
                        subtitle: 'Manage login credentials',
                        icon: Icons.lock_outline_rounded,
                        onTap: () => _showSnackBar(
                          context,
                          'Change password is coming soon.',
                        ),
                      ),
                      SettingsActionTile(
                        title: 'Linked accounts',
                        subtitle: 'No real bank or UPI connections',
                        icon: Icons.account_balance_outlined,
                        onTap: () => _showSnackBar(
                          context,
                          'Not supported. FraudShield never connects to real bank or UPI accounts.',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  SettingsSectionCard(
                    title: 'About',
                    children: [
                      SettingsActionTile(
                        title: 'About FraudShield',
                        subtitle: AppMode.pick(
                          'Version 1.0.0 (Demo) • Project scope',
                          'Version 1.0.0 • Project scope',
                        ),
                        icon: Icons.info_outline_rounded,
                        onTap: () => _showAboutDialog(context),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    height: 52,
                    child: OutlinedButton.icon(
                      onPressed: () => _confirmLogout(context),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.fraudRed,
                        backgroundColor: AppColors.white,
                        side: const BorderSide(
                          color: AppColors.fraudRed,
                          width: 1.4,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: const Icon(Icons.logout_rounded),
                      label: const Text(
                        'Logout',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ProfileHeaderCard extends StatelessWidget {
  const _ProfileHeaderCard({
    required this.profile,
    required this.onEditPressed,
  });

  final UserProfile profile;
  final VoidCallback onEditPressed;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 30,
                  backgroundColor: AppColors.navyPrimary,
                  child: Text(
                    profile.initials,
                    style: const TextStyle(
                      color: AppColors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            profile.name,
                            style: const TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 19,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.infoBlueSoft,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              AppMode.pick('Demo', 'Live'),
                              style: const TextStyle(
                                color: AppColors.navyPrimary,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        profile.email,
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        profile.mobile,
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: onEditPressed,
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.navyPrimary,
                  side: const BorderSide(color: AppColors.borderSubtle),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.edit_outlined, size: 18),
                label: const Text(
                  'Edit profile',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PreferenceSwitchTile extends StatelessWidget {
  const _PreferenceSwitchTile({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return SwitchListTile(
      value: value,
      onChanged: onChanged,
      activeThumbColor: AppColors.white,
      activeTrackColor: AppColors.navyPrimary,
      inactiveThumbColor: AppColors.textSecondary,
      inactiveTrackColor: AppColors.subtleBlueBackground,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
      title: Text(
        title,
        style: const TextStyle(
          color: AppColors.textPrimary,
          fontSize: 15,
          fontWeight: FontWeight.w600,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: const TextStyle(
          color: AppColors.textSecondary,
          fontSize: 12,
        ),
      ),
    );
  }
}
