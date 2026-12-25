import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../models/srs_models.dart';

class ApiException implements Exception {
  ApiException(
    this.message, {
    this.statusCode,
    this.fieldErrors = const {},
  });

  final String message;
  final int? statusCode;
  final Map<String, String> fieldErrors;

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

  Future<http.Response> _send(
    Future<http.Response> request,
    Duration timeout,
  ) async {
    try {
      return await request.timeout(timeout);
    } on TimeoutException {
      throw ApiException('Kết nối quá hạn. Vui lòng kiểm tra mạng và thử lại.');
    } on SocketException {
      throw ApiException(
        'Không thể kết nối đến máy chủ. Vui lòng kiểm tra kết nối mạng.',
      );
    } on http.ClientException {
      throw ApiException(
        'Kết nối mạng bị gián đoạn. Vui lòng thử lại.',
      );
    }
  }

  Future<bool> checkHealth(String baseUrl) async {
    final res = await _send(
      _http.get(_uri(baseUrl, '/api/v1/health'), headers: _headers()),
      const Duration(seconds: 6),
    );
    return res.statusCode == 200;
  }

  Future<({bool googleEnabled, String? googleClientId})> fetchAuthProviders(
    String baseUrl,
  ) async {
    final res = await _send(
      _http.get(_uri(baseUrl, '/api/v1/auth/providers'), headers: _headers()),
      const Duration(seconds: 6),
    );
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
    final res = await _send(
      _http.post(
        _uri(baseUrl, '/api/v1/auth/google'),
        headers: _headers(),
        body: jsonEncode({
          'id_token': idToken,
          'device_name': 'flutter-android',
        }),
      ),
      const Duration(seconds: 12),
    );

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
    final res = await _send(
      _http.post(
        _uri(baseUrl, '/api/v1/auth/register'),
        headers: _headers(),
        body: jsonEncode({
          'name': name,
          'email': email,
          'password': password,
          'daily_goal': dailyGoal,
          'device_name': 'flutter-android',
        }),
      ),
      const Duration(seconds: 12),
    );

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
    final res = await _send(
      _http.post(
        _uri(baseUrl, '/api/v1/auth/login'),
        headers: _headers(),
        body: jsonEncode({
          'email': email,
          'password': password,
          'device_name': 'flutter-android',
        }),
      ),
      const Duration(seconds: 12),
    );

    final body = _decodeJson(res);
    return (
      token: body['token'] as String,
      user: AuthUser.fromJson(Map<String, dynamic>.from(body['user'] as Map)),
    );
  }

  Future<AuthUser> me({required String baseUrl, required String token}) async {
    final res = await _send(
      _http.get(_uri(baseUrl, '/api/v1/auth/me'), headers: _headers(token: token)),
      const Duration(seconds: 8),
    );
    final body = _decodeJson(res);
    return AuthUser.fromJson(Map<String, dynamic>.from(body['user'] as Map));
  }

  Future<void> logout({required String baseUrl, required String token}) async {
    final res = await _send(
      _http.post(
        _uri(baseUrl, '/api/v1/auth/logout'),
        headers: _headers(token: token),
      ),
      const Duration(seconds: 8),
    );
    _decodeJson(res);
  }

  Future<String> sendVerificationLink({
    required String baseUrl,
    required String token,
  }) async {
    final res = await _send(
      _http.post(
        _uri(baseUrl, '/api/v1/auth/email/verification-notification'),
        headers: _headers(token: token),
      ),
      const Duration(seconds: 10),
    );
    return _decodeJson(res)['message'] as String;
  }

  Future<String> sendPasswordResetLink({
    required String baseUrl,
    required String email,
  }) async {
    final res = await _send(
      _http.post(
        _uri(baseUrl, '/api/v1/auth/password/email'),
        headers: _headers(),
        body: jsonEncode({'email': email}),
      ),
      const Duration(seconds: 10),
    );
    return _decodeJson(res)['message'] as String;
  }

  Future<void> deleteAccount({
    required String baseUrl,
    required String token,
  }) async {
    final res = await _send(
      _http.delete(
        _uri(baseUrl, '/api/v1/auth/me'),
        headers: _headers(token: token),
      ),
      const Duration(seconds: 10),
    );
    _decodeJson(res);
  }

  Future<AuthUser> updateProfile({
    required String baseUrl,
    required String token,
    int? dailyGoal,
    String? preferredLevel,
  }) async {
    final res = await _send(
      _http.patch(
        _uri(baseUrl, '/api/v1/auth/me'),
        headers: _headers(token: token),
        body: jsonEncode({
          'daily_goal': ?dailyGoal,
          'preferred_level': ?preferredLevel,
        }),
      ),
      const Duration(seconds: 8),
    );
    final body = _decodeJson(res);
    return AuthUser.fromJson(Map<String, dynamic>.from(body['user'] as Map));
  }

  Future<Map<String, dynamic>> syncSrs({
    required String baseUrl,
    required String token,
    required Map<String, dynamic> payload,
  }) async {
    final res = await _send(
      _http.post(
        _uri(baseUrl, '/api/v1/srs/sync'),
        headers: _headers(token: token),
        body: jsonEncode(payload),
      ),
      const Duration(seconds: 15),
    );
    return _decodeJson(res);
  }

  Future<Map<String, dynamic>> fetchSrsStats({
    required String baseUrl,
    required String token,
    required String today,
  }) async {
    final res = await _send(
      _http.get(
        _uri(
          baseUrl,
          '/api/v1/srs/stats?today=${Uri.encodeQueryComponent(today)}',
        ),
        headers: _headers(token: token),
      ),
      const Duration(seconds: 5),
    );
    return _decodeJson(res);
  }

  Future<Map<String, dynamic>> fetchContentBundle(
    String baseUrl, {
    String? level,
  }) async {
    final query = level != null && level.isNotEmpty
        ? '?level=${Uri.encodeQueryComponent(level)}'
        : '';
    final res = await _send(
      _http.get(_uri(baseUrl, '/api/v1/content/bundle$query'), headers: _headers()),
      const Duration(seconds: 15),
    );
    return _decodeJson(res);
  }

  String _statusFallbackMessage(int statusCode) {
    if (statusCode == 401) {
      return 'Phiên đăng nhập không hợp lệ hoặc đã hết hạn.';
    }
    if (statusCode == 403) return 'Bạn không có quyền thực hiện thao tác này.';
    if (statusCode == 404) return 'Không tìm thấy dữ liệu yêu cầu.';
    if (statusCode == 413) return 'Dữ liệu gửi lên quá lớn.';
    if (statusCode == 429) {
      return 'Bạn thao tác quá nhanh. Vui lòng đợi ít phút rồi thử lại.';
    }
    if (statusCode == 502 || statusCode == 503 || statusCode == 504) {
      return 'Máy chủ đang tạm bận hoặc bảo trì. Vui lòng thử lại sau.';
    }
    return 'Lỗi máy chủ ($statusCode). Vui lòng thử lại.';
  }

  Map<String, dynamic> _decodeJson(http.Response res) {
    dynamic decoded;
    if (res.body.isNotEmpty) {
      try {
        decoded = jsonDecode(res.body);
      } on FormatException {
        throw ApiException(
          res.statusCode >= 200 && res.statusCode < 300
              ? 'Phản hồi máy chủ không hợp lệ. Vui lòng thử lại.'
              : _statusFallbackMessage(res.statusCode),
          statusCode: res.statusCode,
        );
      }
    } else {
      decoded = <String, dynamic>{};
    }

    if (res.statusCode >= 200 && res.statusCode < 300) {
      if (decoded is Map) {
        return Map<String, dynamic>.from(decoded);
      }
      throw ApiException(
        'Phản hồi máy chủ không đúng định dạng.',
        statusCode: res.statusCode,
      );
    }

    final fieldErrors = <String, String>{};
    var message = _statusFallbackMessage(res.statusCode);
    if (decoded is Map) {
      final rawErrors = decoded['errors'];
      if (rawErrors is Map) {
        rawErrors.forEach((key, value) {
          if (value is List && value.isNotEmpty && value.first != null) {
            fieldErrors[key.toString()] = value.first.toString();
          } else if (value is String && value.trim().isNotEmpty) {
            fieldErrors[key.toString()] = value.trim();
          }
        });
      }
      if (fieldErrors.isNotEmpty) {
        message = fieldErrors.values.first;
      } else if (decoded['message'] is String &&
          (decoded['message'] as String).trim().isNotEmpty) {
        message = (decoded['message'] as String).trim();
      }
    }

    throw ApiException(
      message,
      statusCode: res.statusCode,
      fieldErrors: fieldErrors,
    );
  }
}
