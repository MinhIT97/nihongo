import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/srs_models.dart';

class ApiException implements Exception {
  ApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

class ApiClient {
  ApiClient({http.Client? httpClient}) : _http = httpClient ?? http.Client();

  final http.Client _http;

  Uri _uri(String baseUrl, String path) {
    final normalized = baseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    return Uri.parse('$normalized$path');
  }

  Map<String, String> _headers({String? token}) => {
    'Accept': 'application/json',
    'Content-Type': 'application/json',
    if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
  };

  Future<bool> checkHealth(String baseUrl) async {
    final res = await _http
        .get(_uri(baseUrl, '/api/v1/health'), headers: _headers())
        .timeout(const Duration(seconds: 6));
    return res.statusCode == 200;
  }

  Future<({bool googleEnabled, String? googleClientId})> fetchAuthProviders(
    String baseUrl,
  ) async {
    final res = await _http
        .get(_uri(baseUrl, '/api/v1/auth/providers'), headers: _headers())
        .timeout(const Duration(seconds: 6));
    final body = _decodeJson(res);
    return (
      googleEnabled: (body['google_enabled'] as bool?) ?? false,
      googleClientId: body['google_client_id'] as String?,
    );
  }

  Future<({String token, AuthUser user})> googleLogin({
    required String baseUrl,
    required String idToken,
  }) async {
    final res = await _http
        .post(
          _uri(baseUrl, '/api/v1/auth/google'),
          headers: _headers(),
          body: jsonEncode({
            'id_token': idToken,
            'device_name': 'flutter-android',
          }),
        )
        .timeout(const Duration(seconds: 12));

    final body = _decodeJson(res);
    return (
      token: body['token'] as String,
      user: AuthUser.fromJson(Map<String, dynamic>.from(body['user'] as Map)),
    );
  }

  Future<({String token, AuthUser user})> register({
    required String baseUrl,
    required String name,
    required String email,
    required String password,
    int dailyGoal = 20,
  }) async {
    final res = await _http
        .post(
          _uri(baseUrl, '/api/v1/auth/register'),
          headers: _headers(),
          body: jsonEncode({
            'name': name,
            'email': email,
            'password': password,
            'daily_goal': dailyGoal,
            'device_name': 'flutter-android',
          }),
        )
        .timeout(const Duration(seconds: 10));

    final body = _decodeJson(res);
    return (
      token: body['token'] as String,
      user: AuthUser.fromJson(Map<String, dynamic>.from(body['user'] as Map)),
    );
  }

  Future<({String token, AuthUser user})> login({
    required String baseUrl,
    required String email,
    required String password,
  }) async {
    final res = await _http
        .post(
          _uri(baseUrl, '/api/v1/auth/login'),
          headers: _headers(),
          body: jsonEncode({
            'email': email,
            'password': password,
            'device_name': 'flutter-android',
          }),
        )
        .timeout(const Duration(seconds: 10));

    final body = _decodeJson(res);
    return (
      token: body['token'] as String,
      user: AuthUser.fromJson(Map<String, dynamic>.from(body['user'] as Map)),
    );
  }

  Future<AuthUser> me({required String baseUrl, required String token}) async {
    final res = await _http
        .get(_uri(baseUrl, '/api/v1/auth/me'), headers: _headers(token: token))
        .timeout(const Duration(seconds: 8));
    final body = _decodeJson(res);
    return AuthUser.fromJson(Map<String, dynamic>.from(body['user'] as Map));
  }

  Future<void> logout({required String baseUrl, required String token}) async {
    final res = await _http
        .post(
          _uri(baseUrl, '/api/v1/auth/logout'),
          headers: _headers(token: token),
        )
        .timeout(const Duration(seconds: 8));
    _decodeJson(res);
  }

  Future<String> sendVerificationLink({
    required String baseUrl,
    required String token,
  }) async {
    final res = await _http
        .post(
          _uri(baseUrl, '/api/v1/auth/email/verification-notification'),
          headers: _headers(token: token),
        )
        .timeout(const Duration(seconds: 8));
    return _decodeJson(res)['message'] as String;
  }

  Future<String> sendPasswordResetLink({
    required String baseUrl,
    required String email,
  }) async {
    final res = await _http
        .post(
          _uri(baseUrl, '/api/v1/auth/password/email'),
          headers: _headers(),
          body: jsonEncode({'email': email}),
        )
        .timeout(const Duration(seconds: 8));
    return _decodeJson(res)['message'] as String;
  }

  Future<void> deleteAccount({
    required String baseUrl,
    required String token,
  }) async {
    final res = await _http
        .delete(
          _uri(baseUrl, '/api/v1/auth/me'),
          headers: _headers(token: token),
        )
        .timeout(const Duration(seconds: 8));
    _decodeJson(res);
  }

  Future<AuthUser> updateProfile({
    required String baseUrl,
    required String token,
    int? dailyGoal,
    String? preferredLevel,
  }) async {
    final res = await _http
        .patch(
          _uri(baseUrl, '/api/v1/auth/me'),
          headers: _headers(token: token),
          body: jsonEncode({
            'daily_goal': ?dailyGoal,
            'preferred_level': ?preferredLevel,
          }),
        )
        .timeout(const Duration(seconds: 8));
    final body = _decodeJson(res);
    return AuthUser.fromJson(Map<String, dynamic>.from(body['user'] as Map));
  }

  Future<Map<String, dynamic>> syncSrs({
    required String baseUrl,
    required String token,
    required Map<String, dynamic> payload,
  }) async {
    final res = await _http
        .post(
          _uri(baseUrl, '/api/v1/srs/sync'),
          headers: _headers(token: token),
          body: jsonEncode(payload),
        )
        .timeout(const Duration(seconds: 15));
    return _decodeJson(res);
  }

  Future<Map<String, dynamic>> fetchSrsStats({
    required String baseUrl,
    required String token,
    required String today,
  }) async {
    final res = await _http
        .get(
          _uri(
            baseUrl,
            '/api/v1/srs/stats?today=${Uri.encodeQueryComponent(today)}',
          ),
          headers: _headers(token: token),
        )
        .timeout(const Duration(seconds: 3));
    return _decodeJson(res);
  }

  Future<Map<String, dynamic>> fetchContentBundle(
    String baseUrl, {
    String? level,
  }) async {
    final query = level != null && level.isNotEmpty
        ? '?level=${Uri.encodeQueryComponent(level)}'
        : '';
    final res = await _http
        .get(_uri(baseUrl, '/api/v1/content/bundle$query'), headers: _headers())
        .timeout(const Duration(seconds: 15));
    return _decodeJson(res);
  }

  Map<String, dynamic> _decodeJson(http.Response res) {
    final decoded = res.body.isEmpty
        ? <String, dynamic>{}
        : jsonDecode(res.body);
    if (res.statusCode >= 200 && res.statusCode < 300) {
      return Map<String, dynamic>.from(decoded as Map);
    }

    var message = 'Lỗi máy chủ (${res.statusCode})';
    if (decoded is Map) {
      if (decoded['message'] is String) {
        message = decoded['message'] as String;
      } else if (decoded['errors'] is Map &&
          (decoded['errors'] as Map).isNotEmpty) {
        final first = (decoded['errors'] as Map).values.first;
        if (first is List && first.isNotEmpty) {
          message = first.first.toString();
        }
      }
    }
    throw ApiException(message, statusCode: res.statusCode);
  }
}
