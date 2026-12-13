class ApiConfig {
  /// URL API mặc định trỏ tới domain chính thức; có thể override lúc build bằng:
  /// --dart-define=API_BASE_URL=https://...
  static const String defaultBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://nihongo.minhnv.work',
  );

  /// Google Web Client ID (dùng để lấy idToken xác thực trên server).
  /// Nếu để trống lúc build, app sẽ tự lấy từ endpoint /api/v1/auth/providers.
  static const String googleServerClientId = String.fromEnvironment(
    'GOOGLE_SERVER_CLIENT_ID',
    defaultValue: '',
  );
}
