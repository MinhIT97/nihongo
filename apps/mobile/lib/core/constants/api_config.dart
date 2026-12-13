class ApiConfig {
  /// URL API mặc định trỏ tới domain chính thức; có thể override lúc build bằng:
  /// --dart-define=API_BASE_URL=https://...
  static const String defaultBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://nihongo.minhnv.work',
  );
}
