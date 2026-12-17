import 'package:flutter/foundation.dart';

import '../models/user_profile.dart';
import '../services/auth_service.dart';

/// Shared state for the signed-in user: session, profile and notification settings.
///
/// With the default [DemoAuthService] it behaves like the original demo
/// provider. With `ApiAuthService` it logs in against the Spring Boot backend.
class UserProvider extends ChangeNotifier {
  UserProvider({UserProfile? initialProfile, AuthService? authService})
    : _initialProfile = initialProfile ?? defaultProfile,
      _profile = initialProfile ?? defaultProfile,
      _auth = authService ?? const DemoAuthService();

  static const UserProfile defaultProfile = UserProfile(
    name: 'Aarav Sharma',
    email: 'aarav.sharma@fraudshield.demo',
    mobile: '+91 9876543210',
    highRiskAlerts: true,
    mediumRiskAlerts: true,
    weeklySummary: false,
  );

  final UserProfile _initialProfile;
  final AuthService _auth;
  UserProfile _profile;
  AuthSession? _session;

  UserProfile get profile => _profile;

  /// The logged-in account, or `null` before login and after logout.
  AuthSession? get session => _session;

  bool get isLoggedIn => _session != null;

  /// True for the offline demo (sample data, no backend).
  bool get isDemo => _auth.isDemo;

  /// True when the logged-in account has the ADMIN role.
  bool get isAdmin => _session?.isAdmin ?? false;

  /// Signs in and loads the account's profile. Throws on bad credentials or
  /// network errors; the message is safe to show.
  Future<void> login(String email, String password) async {
    final AuthSession session = await _auth.login(email, password);
    _applySession(session);
  }

  Future<void> register({
    required String fullName,
    required String email,
    required String mobile,
    required String password,
  }) {
    return _auth.register(
      fullName: fullName,
      email: email,
      mobile: mobile,
      password: password,
    );
  }

  /// Restores a saved login on app start. Returns true when still signed in.
  Future<bool> restoreSession() async {
    try {
      final AuthSession? session = await _auth.restoreSession();
      if (session == null) {
        return false;
      }
      _applySession(session);
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Signs out (clears the saved token) and restores the default profile.
  Future<void> logout() async {
    await _auth.logout();
    reset();
  }

  void _applySession(AuthSession session) {
    _session = session;
    if (!_auth.isDemo) {
      _profile = _profile.copyWith(
        name: session.fullName,
        email: session.email,
        mobile: session.mobile,
      );
    }
    notifyListeners();
  }

  /// Updates the user's display name and mobile number from Edit Profile.
  ///
  /// The change shows immediately; with the backend connected it is also saved
  /// to the server. If saving fails the previous values are restored.
  void updateProfile({
    required String name,
    required String mobile,
  }) {
    final String cleanName = name.trim();
    final String cleanMobile = mobile.trim();
    if (_profile.name == cleanName && _profile.mobile == cleanMobile) {
      return;
    }

    final UserProfile previous = _profile;
    _profile = _profile.copyWith(
      name: cleanName,
      mobile: cleanMobile,
    );
    notifyListeners();

    final AuthSession? current = _session;
    if (!_auth.isDemo && current != null) {
      _auth
          .updateProfile(current: current, fullName: cleanName, mobile: cleanMobile)
          .then((AuthSession updated) {
            _session = updated;
          })
          .catchError((Object error) {
            _profile = previous;
            lastError = '$error';
            notifyListeners();
          });
    }
  }

  /// Last background error (e.g. a failed profile save), for screens to show.
  String? lastError;

  void setHighRiskAlerts(bool value) {
    _updatePreferences(highRiskAlerts: value);
  }

  void setMediumRiskAlerts(bool value) {
    _updatePreferences(mediumRiskAlerts: value);
  }

  void setWeeklySummary(bool value) {
    _updatePreferences(weeklySummary: value);
  }

  void _updatePreferences({
    bool? highRiskAlerts,
    bool? mediumRiskAlerts,
    bool? weeklySummary,
  }) {
    final UserProfile next = _profile.copyWith(
      highRiskAlerts: highRiskAlerts,
      mediumRiskAlerts: mediumRiskAlerts,
      weeklySummary: weeklySummary,
    );
    if (next.highRiskAlerts == _profile.highRiskAlerts &&
        next.mediumRiskAlerts == _profile.mediumRiskAlerts &&
        next.weeklySummary == _profile.weeklySummary) {
      return;
    }
    _profile = next;
    notifyListeners();
  }

  /// Restores the initial profile and notification toggles (e.g. on logout).
  void reset() {
    _profile = _initialProfile;
    _session = null;
    lastError = null;
    notifyListeners();
  }
}
