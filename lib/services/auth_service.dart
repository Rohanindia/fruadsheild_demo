/// Logged-in account returned by an [AuthService].
class AuthSession {
  const AuthSession({
    required this.userId,
    required this.fullName,
    required this.email,
    required this.mobile,
    required this.role,
    this.token,
  });

  final String userId;
  final String fullName;
  final String email;
  final String mobile;

  /// `USER` or `ADMIN`.
  final String role;

  /// JWT for the REST API; `null` in demo mode.
  final String? token;

  bool get isAdmin => role == 'ADMIN';

  AuthSession copyWith({String? fullName, String? mobile}) {
    return AuthSession(
      userId: userId,
      fullName: fullName ?? this.fullName,
      email: email,
      mobile: mobile ?? this.mobile,
      role: role,
      token: token,
    );
  }
}

/// Authentication contract. [DemoAuthService] keeps the offline demo working;
/// `ApiAuthService` talks to the Spring Boot backend.
abstract class AuthService {
  /// True when no backend is used (sample data only).
  bool get isDemo;

  Future<AuthSession> login(String email, String password);

  Future<void> register({
    required String fullName,
    required String email,
    required String mobile,
    required String password,
  });

  /// Returns the saved session if its token is still valid, otherwise `null`.
  Future<AuthSession?> restoreSession();

  Future<void> logout();

  Future<AuthSession> updateProfile({
    required AuthSession current,
    required String fullName,
    required String mobile,
  });
}

/// Offline demo authentication: accepts any valid-looking credentials after a
/// short delay. Never stores passwords.
class DemoAuthService implements AuthService {
  const DemoAuthService({this.delay = const Duration(seconds: 1)});

  final Duration delay;

  static const AuthSession demoSession = AuthSession(
    userId: 'USR-DEMO',
    fullName: 'Aarav Sharma',
    email: 'aarav.sharma@fraudshield.demo',
    mobile: '+91 9876543210',
    role: 'USER',
  );

  @override
  bool get isDemo => true;

  Future<void> _wait() async {
    if (delay > Duration.zero) {
      await Future<void>.delayed(delay);
    }
  }

  @override
  Future<AuthSession> login(String email, String password) async {
    await _wait();
    return demoSession;
  }

  @override
  Future<void> register({
    required String fullName,
    required String email,
    required String mobile,
    required String password,
  }) => _wait();

  @override
  Future<AuthSession?> restoreSession() async => null;

  @override
  Future<void> logout() async {}

  @override
  Future<AuthSession> updateProfile({
    required AuthSession current,
    required String fullName,
    required String mobile,
  }) async => current.copyWith(fullName: fullName, mobile: mobile);
}
