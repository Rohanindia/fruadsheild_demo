import 'package:shared_preferences/shared_preferences.dart';

import '../auth_service.dart';
import 'api_client.dart';
import 'json_mappers.dart';

/// [AuthService] backed by `/api/auth/*` and `/api/users/me`.
///
/// Only the JWT is persisted (in SharedPreferences) so the user stays logged in
/// across app restarts until the token expires. The password is never stored.
class ApiAuthService implements AuthService {
  ApiAuthService(this._client);

  static const String _tokenKey = 'fraudshield.jwt';

  final ApiClient _client;

  @override
  bool get isDemo => false;

  @override
  Future<AuthSession> login(String email, String password) async {
    final dynamic json = await _client.post(
      '/api/auth/login',
      body: <String, dynamic>{'email': email.trim(), 'password': password},
    );
    final Map<String, dynamic> body = json as Map<String, dynamic>;
    final String token = body['accessToken'] as String;
    final Map<String, dynamic> user = body['user'] as Map<String, dynamic>;

    _client.token = token;
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, token);

    return _sessionFromUser(user, token);
  }

  @override
  Future<void> register({
    required String fullName,
    required String email,
    required String mobile,
    required String password,
  }) async {
    await _client.post(
      '/api/auth/register',
      body: <String, dynamic>{
        'fullName': fullName.trim(),
        'email': email.trim(),
        'mobile': normalizeMobileForApi(mobile),
        'password': password,
      },
    );
  }

  @override
  Future<AuthSession?> restoreSession() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String? token = prefs.getString(_tokenKey);
    if (token == null || token.isEmpty) {
      return null;
    }
    _client.token = token;
    try {
      final dynamic me = await _client.get('/api/users/me');
      return _sessionFromUser(me as Map<String, dynamic>, token);
    } on ApiException catch (e) {
      if (e.isUnauthorized || e.statusCode == 404) {
        await _clearToken();
        return null;
      }
      rethrow;
    }
  }

  @override
  Future<void> logout() async {
    try {
      if (_client.token != null) {
        await _client.post('/api/auth/logout');
      }
    } on ApiException {
      // Stateless JWT: logging out locally is enough even if the call fails.
    } finally {
      await _clearToken();
    }
  }

  @override
  Future<AuthSession> updateProfile({
    required AuthSession current,
    required String fullName,
    required String mobile,
  }) async {
    final dynamic json = await _client.put(
      '/api/users/me',
      body: <String, dynamic>{
        'fullName': fullName.trim(),
        'mobile': normalizeMobileForApi(mobile),
      },
    );
    return _sessionFromUser(json as Map<String, dynamic>, current.token);
  }

  Future<void> _clearToken() async {
    _client.token = null;
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
  }

  static AuthSession _sessionFromUser(Map<String, dynamic> user, String? token) {
    return AuthSession(
      userId: user['id'] as String,
      fullName: user['fullName'] as String,
      email: user['email'] as String,
      mobile: user['mobile'] as String? ?? '',
      role: user['role'] as String? ?? 'USER',
      token: token,
    );
  }
}
