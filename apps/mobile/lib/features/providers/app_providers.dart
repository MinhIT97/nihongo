import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/constants/api_config.dart';
import '../../core/services/tts_service.dart';
import '../../core/srs/fsrs_scheduler.dart';
import '../../data/local/app_database.dart';
import '../../data/models/srs_models.dart';
import '../../data/remote/api_client.dart';

final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(() => db.close());
  return db;
});

final ttsServiceProvider = Provider<TtsService>((ref) {
  final tts = TtsService();
  ref.onDispose(() => tts.stop());
  return tts;
});

final fsrsSchedulerProvider = Provider<FsrsScheduler>((ref) => const FsrsScheduler());

final apiClientProvider = Provider<ApiClient>((ref) => ApiClient());

final appInitProvider = FutureProvider<void>((ref) async {
  final db = ref.read(appDatabaseProvider);
  await db.ensureSeededFromAssets();
});

final dashboardSummaryProvider = FutureProvider<StudyDashboardSummary>((ref) async {
  await ref.watch(appInitProvider.future);
  return ref.read(appDatabaseProvider).getDashboardSummary();
});

class AppSettingsState {
  const AppSettingsState({
    required this.apiBaseUrl,
    required this.dailyGoal,
    required this.showFurigana,
    required this.showRomaji,
    required this.darkMode,
    this.token,
    this.user,
    this.lastSyncedAt,
  });

  final String apiBaseUrl;
  final int dailyGoal;
  final bool showFurigana;
  final bool showRomaji;
  final bool darkMode;
  final String? token;
  final AuthUser? user;
  final String? lastSyncedAt;

  bool get isLoggedIn => token != null && token!.isNotEmpty && user != null;

  AppSettingsState copyWith({
    String? apiBaseUrl,
    int? dailyGoal,
    bool? showFurigana,
    bool? showRomaji,
    bool? darkMode,
    String? token,
    AuthUser? user,
    String? lastSyncedAt,
    bool clearAuth = false,
  }) {
    return AppSettingsState(
      apiBaseUrl: apiBaseUrl ?? this.apiBaseUrl,
      dailyGoal: dailyGoal ?? this.dailyGoal,
      showFurigana: showFurigana ?? this.showFurigana,
      showRomaji: showRomaji ?? this.showRomaji,
      darkMode: darkMode ?? this.darkMode,
      token: clearAuth ? null : (token ?? this.token),
      user: clearAuth ? null : (user ?? this.user),
      lastSyncedAt: clearAuth ? null : (lastSyncedAt ?? this.lastSyncedAt),
    );
  }
}

class AppSettingsNotifier extends Notifier<AppSettingsState> {
  static const _kBaseUrl = 'api_base_url';
  static const _kDailyGoal = 'daily_goal';
  static const _kFurigana = 'show_furigana';
  static const _kRomaji = 'show_romaji';
  static const _kDarkMode = 'dark_mode';
  static const _kToken = 'auth_token';
  static const _kUser = 'auth_user';
  static const _kLastSync = 'last_synced_at';

  @override
  AppSettingsState build() {
    _load();
    return const AppSettingsState(
      apiBaseUrl: ApiConfig.defaultBaseUrl,
      dailyGoal: 20,
      showFurigana: true,
      showRomaji: true,
      darkMode: false,
    );
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    AuthUser? savedUser;
    final rawUser = prefs.getString(_kUser);
    if (rawUser != null && rawUser.isNotEmpty) {
      try {
        savedUser = AuthUser.fromJson(jsonDecode(rawUser) as Map<String, dynamic>);
      } catch (_) {}
    }

    state = AppSettingsState(
      apiBaseUrl: ApiConfig.defaultBaseUrl,
      dailyGoal: prefs.getInt(_kDailyGoal) ?? 20,
      showFurigana: prefs.getBool(_kFurigana) ?? true,
      showRomaji: prefs.getBool(_kRomaji) ?? true,
      darkMode: prefs.getBool(_kDarkMode) ?? false,
      token: prefs.getString(_kToken),
      user: savedUser,
      lastSyncedAt: prefs.getString(_kLastSync),
    );
  }

  Future<void> setApiBaseUrl(String url) async {
    final cleaned = url.trim();
    if (cleaned.isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kBaseUrl, cleaned);
    state = state.copyWith(apiBaseUrl: cleaned);
  }

  Future<void> setDailyGoal(int goal) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kDailyGoal, goal);
    state = state.copyWith(dailyGoal: goal);
    if (state.isLoggedIn) {
      try {
        final updated = await ref.read(apiClientProvider).updateProfile(
              baseUrl: state.apiBaseUrl,
              token: state.token!,
              dailyGoal: goal,
            );
        await _persistAuth(state.token!, updated);
      } catch (_) {}
    }
  }

  Future<void> toggleFurigana(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kFurigana, value);
    state = state.copyWith(showFurigana: value);
  }

  Future<void> toggleRomaji(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kRomaji, value);
    state = state.copyWith(showRomaji: value);
  }

  Future<void> toggleDarkMode(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kDarkMode, value);
    state = state.copyWith(darkMode: value);
  }

  Future<void> login(String email, String password) async {
    final result = await ref.read(apiClientProvider).login(
          baseUrl: state.apiBaseUrl,
          email: email,
          password: password,
        );
    await _persistAuth(result.token, result.user);
    await syncNow();
  }

  Future<void> register(String name, String email, String password) async {
    final result = await ref.read(apiClientProvider).register(
          baseUrl: state.apiBaseUrl,
          name: name,
          email: email,
          password: password,
          dailyGoal: state.dailyGoal,
        );
    await _persistAuth(result.token, result.user);
    await syncNow();
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kToken);
    await prefs.remove(_kUser);
    await prefs.remove(_kLastSync);
    state = state.copyWith(clearAuth: true);
  }

  Future<String> syncNow() async {
    if (!state.isLoggedIn) {
      throw ApiException('Vui lòng đăng nhập tài khoản trước khi đồng bộ.');
    }

    final db = ref.read(appDatabaseProvider);
    final api = ref.read(apiClientProvider);

    final payload = await db.buildPendingSyncPayload(since: state.lastSyncedAt);
    final response = await api.syncSrs(
      baseUrl: state.apiBaseUrl,
      token: state.token!,
      payload: payload,
    );
    await db.applyServerSyncResponse(response);

    final serverTime = response['server_time'] as String? ?? DateTime.now().toUtc().toIso8601String();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kLastSync, serverTime);
    state = state.copyWith(lastSyncedAt: serverTime);
    ref.invalidate(dashboardSummaryProvider);

    final accepted = response['accepted'] as Map<String, dynamic>? ?? const {};
    return 'Đã đồng bộ ${accepted['cards'] ?? 0} thẻ, ${accepted['review_logs'] ?? 0} lượt ôn.';
  }

  Future<String> refreshContentFromServer() async {
    final api = ref.read(apiClientProvider);
    final db = ref.read(appDatabaseProvider);
    final bundle = await api.fetchContentBundle(state.apiBaseUrl);
    await db.seedFromLists(
      kanas: (bundle['kanas'] as List<dynamic>).cast<Map<String, dynamic>>(),
      kanjis: (bundle['kanjis'] as List<dynamic>).cast<Map<String, dynamic>>(),
      vocabularies: (bundle['vocabularies'] as List<dynamic>).cast<Map<String, dynamic>>(),
      grammars: (bundle['grammars'] as List<dynamic>).cast<Map<String, dynamic>>(),
    );
    ref.invalidate(dashboardSummaryProvider);
    return 'Đã cập nhật dữ liệu bài học mới nhất.';
  }

  Future<void> _persistAuth(String token, AuthUser user) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kToken, token);
    await prefs.setString(
      _kUser,
      jsonEncode({
        'id': user.id,
        'name': user.name,
        'email': user.email,
        'daily_goal': user.dailyGoal,
        'preferred_level': user.preferredLevel,
      }),
    );
    await prefs.setInt(_kDailyGoal, user.dailyGoal);
    state = state.copyWith(token: token, user: user, dailyGoal: user.dailyGoal);
  }
}

final appSettingsProvider = NotifierProvider<AppSettingsNotifier, AppSettingsState>(
  AppSettingsNotifier.new,
);
