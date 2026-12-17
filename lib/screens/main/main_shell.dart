import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../providers/transaction_provider.dart';
import '../../providers/user_provider.dart';
import '../../theme/app_colors.dart';
import '../admin/admin_screen.dart';
import '../alerts/alerts_screen.dart';
import '../dashboard/dashboard_screen.dart';
import '../profile/profile_screen.dart';
import '../risk_check/check_risk_screen.dart';
import '../transactions/transaction_history_screen.dart';

/// Main application shell hosting the 5 primary tabs (plus Admin for
/// administrator accounts) via Material 3 [NavigationBar], preserving each
/// tab's state with [IndexedStack].
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _selectedIndex = 0;
  late final List<Widget> _tabs;
  late final bool _showAdmin;

  @override
  void initState() {
    super.initState();
    _showAdmin = context.read<UserProvider>().isAdmin;
    _tabs = [
      DashboardScreen(
        onAlertsTap: () {
          setState(() {
            _selectedIndex = 3;
          });
        },
      ),
      const TransactionHistoryScreen(),
      const CheckRiskScreen(),
      const AlertsScreen(),
      const ProfileScreen(),
      if (_showAdmin) const AdminScreen(),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _selectedIndex,
        children: _tabs,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        backgroundColor: AppColors.white,
        surfaceTintColor: AppColors.transparent,
        indicatorColor: AppColors.infoBlueSoft,
        onDestinationSelected: (int index) {
          setState(() {
            _selectedIndex = index;
          });
        },
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.home_outlined, color: AppColors.textSecondary),
            selectedIcon: Icon(Icons.home_rounded, color: AppColors.navyPrimary),
            label: 'Home',
          ),
          const NavigationDestination(
            icon: Icon(
              Icons.receipt_long_outlined,
              color: AppColors.textSecondary,
            ),
            selectedIcon: Icon(
              Icons.receipt_long_rounded,
              color: AppColors.navyPrimary,
            ),
            label: 'Transactions',
          ),
          const NavigationDestination(
            icon: Icon(Icons.shield_outlined, color: AppColors.textSecondary),
            selectedIcon: Icon(
              Icons.shield_rounded,
              color: AppColors.navyPrimary,
            ),
            label: 'Check Risk',
          ),
          const NavigationDestination(
            icon: _AlertsNavIcon(selected: false),
            selectedIcon: _AlertsNavIcon(selected: true),
            label: 'Alerts',
          ),
          const NavigationDestination(
            icon: Icon(
              Icons.person_outline_rounded,
              color: AppColors.textSecondary,
            ),
            selectedIcon: Icon(
              Icons.person_rounded,
              color: AppColors.navyPrimary,
            ),
            label: 'Profile',
          ),
          if (_showAdmin)
            const NavigationDestination(
              icon: Icon(
                Icons.admin_panel_settings_outlined,
                color: AppColors.textSecondary,
              ),
              selectedIcon: Icon(
                Icons.admin_panel_settings_rounded,
                color: AppColors.navyPrimary,
              ),
              label: 'Admin',
            ),
        ],
      ),
    );
  }
}

/// Rebuilds only the Alerts icon badge when [TransactionProvider.unreviewedAlertCount]
/// changes, keeping the rest of [MainShell] untouched.
class _AlertsNavIcon extends StatelessWidget {
  const _AlertsNavIcon({required this.selected});

  final bool selected;

  @override
  Widget build(BuildContext context) {
    final int unreviewedCount = context.select<TransactionProvider, int>(
      (TransactionProvider provider) => provider.unreviewedAlertCount,
    );

    return Badge.count(
      count: unreviewedCount,
      isLabelVisible: unreviewedCount > 0,
      backgroundColor: AppColors.fraudRed,
      textColor: AppColors.white,
      child: Icon(
        selected ? Icons.notifications_rounded : Icons.notifications_outlined,
        color: selected ? AppColors.navyPrimary : AppColors.textSecondary,
      ),
    );
  }
}
