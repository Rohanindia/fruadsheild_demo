import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

/// Error returned by the FraudShield REST API (or by the network), carrying a
/// message that is safe to show to the user.
class ApiException implements Exception {
  const ApiException(
    this.message, {
    this.statusCode,
    this.fieldErrors = const <String, String>{},
  });

  final String message;

  /// HTTP status code, or `null` when the server could not be reached.
  final int? statusCode;

  /// Per-field validation messages from a `400 Bad Request`.
  final Map<String, String> fieldErrors;

  bool get isUnauthorized => statusCode == 401;
  bool get isForbidden => statusCode == 403;
  bool get isNetworkError => statusCode == null;
  bool get isPredictionUnavailable => statusCode == 503;

  @override
  String toString() => message;
}

/// Thin JSON-over-HTTP client for the Spring Boot backend.
///
/// Adds `Authorization: Bearer <token>` when a token is set, applies a timeout,
/// and turns the backend's standard error JSON into [ApiException].
class ApiClient {
  ApiClient({
    required this.baseUrl,
    http.Client? httpClient,
    this.timeout = const Duration(seconds: 15),
  }) : _http = httpClient ?? http.Client();

  final String baseUrl;
  final Duration timeout;
  final http.Client _http;

  String? _token;

  /// Called when an authenticated request answers 401 (expired or invalid JWT).
  void Function()? onUnauthorized;

  String? get token => _token;

  set token(String? value) {
    _token = value;
  }

  Future<dynamic> get(String path, {Map<String, String>? query}) =>
      _send('GET', path, query: query);

  Future<dynamic> post(String path, {Object? body}) =>
      _send('POST', path, body: body);

  Future<dynamic> put(String path, {Object? body}) =>
      _send('PUT', path, body: body);

  Future<dynamic> patch(String path, {Object? body}) =>
      _send('PATCH', path, body: body);

  Uri _uri(String path, Map<String, String>? query) {
    final String base = baseUrl.endsWith('/')
        ? baseUrl.substring(0, baseUrl.length - 1)
        : baseUrl;
    final Uri uri = Uri.parse('$base$path');
    if (query == null || query.isEmpty) {
      return uri;
    }
    return uri.replace(queryParameters: query);
  }

  Future<dynamic> _send(
    String method,
    String path, {
    Map<String, String>? query,
    Object? body,
  }) async {
    final http.Request request = http.Request(method, _uri(path, query));
    request.headers['Accept'] = 'application/json';
    if (_token != null) {
      request.headers['Authorization'] = 'Bearer $_token';
    }
    if (body != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode(body);
    }

    final http.Response response;
    try {
      final http.StreamedResponse streamed = await _http
          .send(request)
          .timeout(timeout);
      response = await http.Response.fromStream(streamed).timeout(timeout);
    } on TimeoutException {
      throw const ApiException(
        'The server took too long to respond. Check your connection and try again.',
      );
    } on http.ClientException {
      throw ApiException(
        'Cannot reach the FraudShield server at $baseUrl. '
        'Check that the backend is running and the phone is on the same network.',
      );
    }

    final dynamic decoded = _decode(response);
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return decoded;
    }

    if (response.statusCode == 401 && _token != null) {
      onUnauthorized?.call();
    }

    String message = _defaultMessage(response.statusCode);
    Map<String, String> fieldErrors = const <String, String>{};
    if (decoded is Map<String, dynamic>) {
      final dynamic serverMessage = decoded['message'];
      if (serverMessage is String && serverMessage.trim().isNotEmpty) {
        message = serverMessage;
      }
      final dynamic errors = decoded['fieldErrors'];
      if (errors is Map && errors.isNotEmpty) {
        fieldErrors = errors.map(
          (dynamic key, dynamic value) => MapEntry('$key', '$value'),
        );
        message = '$message: ${fieldErrors.values.join(' ')}';
      }
    }
    throw ApiException(
      message,
      statusCode: response.statusCode,
      fieldErrors: fieldErrors,
    );
  }

  static dynamic _decode(http.Response response) {
    if (response.bodyBytes.isEmpty) {
      return null;
    }
    try {
      return jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      return null;
    }
  }

  static String _defaultMessage(int status) => switch (status) {
    400 => 'Some of the details are not valid.',
    401 => 'Your session has expired. Please log in again.',
    403 => 'You do not have permission to do that.',
    404 => 'The requested record was not found.',
    409 => 'That record already exists.',
    503 => 'The risk prediction service is unavailable. Please try again shortly.',
    _ => 'Something went wrong on the server (HTTP $status).',
  };

  void close() => _http.close();
}
