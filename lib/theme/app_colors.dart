import 'package:material_ui/material_ui.dart';

/// Centralized color palette for FraudShield.
///
/// All screens and widgets must reference colors from [AppColors] rather than
/// hardcoding color values inside UI files.
class AppColors {
  AppColors._();

  // Brand & Surface Colors (blue fintech theme).
  // The `navy*` names are kept so existing widgets pick up the new brand blue.
  static const Color navyPrimary = Color(0xFF2457F5);
  static const Color navySecondary = Color(0xFF3D72FF);
  static const Color blueAccent = Color(0xFF2457F5);
  static const Color blueDeep = Color(0xFF1A3FC4);
  static const Color white = Colors.white;
  static const Color transparent = Colors.transparent;
  static const Color subtleBlueBackground = Color(0xFFF4F6FB);
  static const Color infoBlueSoft = Color(0xFFE3EBFF);
  static const Color borderSubtle = Color(0xFFE6EBF5);
  static const Color shadowSoft = Color(0x142457F5);

  // Text Colors
  static const Color textPrimary = Color(0xFF111827);
  static const Color textSecondary = Color(0xFF6B7280);
  static const Color textOnNavy = Colors.white;
  static const Color textOnNavyMuted = Color(0xFFDCE5FF);

  // Risk & Status Colors
  static const Color safeGreen = Color(0xFF16A34A);
  static const Color safeGreenSoft = Color(0xFFDCFCE7);
  static const Color safeGreenOnDark = Color(0xFF86EFAC);

  static const Color warningAmber = Color(0xFFD97706);
  static const Color warningAmberSoft = Color(0xFFFEF3C7);

  static const Color fraudRed = Color(0xFFDC2626);
  static const Color fraudRedSoft = Color(0xFFFEE2E2);
}
