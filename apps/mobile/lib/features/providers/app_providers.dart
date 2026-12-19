import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/constants/api_config.dart';
import '../../core/constants/jlpt_levels.dart';
import '../../core/gamification/gamification_engine.dart';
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

final fsrsSchedulerProvider = Provider<FsrsScheduler>(
  (ref) => const FsrsScheduler(),
);

final apiClientProvider = Provider<ApiClient>((ref) => ApiClient());

final appInitProvider = FutureProvider<void>((ref) async {
  final db = ref.read(appDatabaseProvider);
  await db.ensureSeededFromAssets();
});

final dashboardSummaryProvider = FutureProvider<StudyDashboardSummary>((
  ref,
) async {
  await ref.watch(appInitProvider.future);
  final settings = ref.watch(appSettingsProvider);
  final localSummary = await ref
      .read(appDatabaseProvider)
      .getDashboardSummary(jlptLevel: settings.preferredLevel);
  if (!settings.isLoggedIn) return localSummary;

  try {
    final now = DateTime.now();
    final today =
        '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    final stats = await ref
        .read(apiClientProvider)
        .fetchSrsStats(
          baseUrl: settings.apiBaseUrl,
          token: settings.token!,
          today: today,
        );
    final recentDays = (stats['recent_days'] as List<dynamic>? ?? const [])
        .whereType<Map>()
        .map((day) => Map<String, dynamic>.from(day))
        .where(
          (day) => day['study_date'] is String && day['reviews_count'] is num,
        )
        .fold<Map<String, int>>({}, (result, day) {
          result[day['study_date'] as String] = (day['reviews_count'] as num)
              .toInt();
          return result;
        });
    return StudyDashboardSummary(
      totalVocab: localSummary.totalVocab,
      totalKanji: localSummary.totalKanji,
      totalKana: localSummary.totalKana,
      totalGrammar: localSummary.totalGrammar,
      dueVocabCount: localSummary.dueVocabCount,
      dueKanjiCount: localSummary.dueKanjiCount,
      weakCount: localSummary.weakCount,
      newVocabAvailable: localSummary.newVocabAvailable,
      masteredCount: localSummary.masteredCount,
      todayReviews:
          (stats['today_reviews'] as num?)?.toInt() ??
          localSummary.todayReviews,
      streakDays:
          (stats['streak_days'] as num?)?.toInt() ?? localSummary.streakDays,
      unsyncedChanges: localSummary.unsyncedChanges,
      recentDailyReviews: recentDays.isEmpty
          ? localSummary.recentDailyReviews
          : recentDays,
    );
  } catch (_) {
    return localSummary;
  }
});

final gamificationProvider = FutureProvider<GamificationSnapshot>((ref) async {
  final summary = await ref.watch(dashboardSummaryProvider.future);
  final bonusXp = ref.watch(appSettingsProvider.select((s) => s.bonusXp));
  return ref.read(appDatabaseProvider).getGamificationSnapshot(
        bonusXp: bonusXp,
        streakOverride: summary.streakDays,
        masteredOverride: summary.masteredCount,
      );
});

final levelCountsProvider =
    FutureProvider<Map<String, ({int vocab, int kanji, int grammar})>>((
      ref,
    ) async {
      await ref.watch(appInitProvider.future);
      return ref.read(appDatabaseProvider).getLevelContentCounts();
    });

const List<String> kDefaultPinnedItems = [
  'topic:vocab:Chào hỏi & Giao tiếp',
  'topic:kanji:Số đếm & Tiền tệ',
  'mode:kaiwa',
  'mode:builder',
  'mode:listening',
  'mode:jlpt',
];

class AppSettingsState {
  const AppSettingsState({
    required this.apiBaseUrl,
    required this.dailyGoal,
    this.preferredLevel = 'N5',
    required this.showFurigana,
    required this.showRomaji,
    required this.darkMode,
    this.bonusXp = 0,
    this.pinnedItems = kDefaultPinnedItems,
    this.token,
    this.user,
    this.lastSyncedAt,
    this.googleClientId,
  });

  final String apiBaseUrl;
  final int dailyGoal;
  final String preferredLevel;
  final bool showFurigana;
  final bool showRomaji;
  final bool darkMode;
  final int bonusXp;
  final List<String> pinnedItems;
  final String? token;
  final AuthUser? user;
  final String? lastSyncedAt;
  final String? googleClientId;

  bool get isLoggedIn => token != null && token!.isNotEmpty && user != null;

  AppSettingsState copyWith({
    String? apiBaseUrl,
    int? dailyGoal,
    String? preferredLevel,
    bool? showFurigana,
    bool? showRomaji,
    bool? darkMode,
    int? bonusXp,
    List<String>? pinnedItems,
    String? token,
    AuthUser? user,
    String? lastSyncedAt,
    String? googleClientId,
    bool clearAuth = false,
  }) {
    return AppSettingsState(
      apiBaseUrl: apiBaseUrl ?? this.apiBaseUrl,
      dailyGoal: dailyGoal ?? this.dailyGoal,
      preferredLevel: preferredLevel ?? this.preferredLevel,
      showFurigana: showFurigana ?? this.showFurigana,
      showRomaji: showRomaji ?? this.showRomaji,
      darkMode: darkMode ?? this.darkMode,
      bonusXp: bonusXp ?? this.bonusXp,
      pinnedItems: pinnedItems ?? this.pinnedItems,
      token: clearAuth ? null : (token ?? this.token),
      user: clearAuth ? null : (user ?? this.user),
      lastSyncedAt: clearAuth ? null : (lastSyncedAt ?? this.lastSyncedAt),
      googleClientId: googleClientId ?? this.googleClientId,
    );
  }
}

class AppSettingsNotifier extends Notifier<AppSettingsState> {
  static const _secureStorage = FlutterSecureStorage();
  static const _kBaseUrl = 'api_base_url';
  static const _kDailyGoal = 'daily_goal';
  static const _kPreferredLevel = 'preferred_level';
  static const _kFurigana = 'show_furigana';
  static const _kRomaji = 'show_romaji';
  static const _kDarkMode = 'dark_mode';
  static const _kBonusXp = 'bonus_xp';
  static const _kPinnedItems = 'pinned_items';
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
    String? token;
    try {
      token = await _secureStorage.read(key: _kToken);
    } catch (_) {}
    if (token == null) {
      final legacyToken = prefs.getString(_kToken);
      if (legacyToken != null && legacyToken.isNotEmpty) {
        try {
          await _secureStorage.write(key: _kToken, value: legacyToken);
          await prefs.remove(_kToken);
          token = legacyToken;
        } catch (_) {}
      }
    }
    AuthUser? savedUser;
    final rawUser = prefs.getString(_kUser);
    if (rawUser != null && rawUser.isNotEmpty) {
      try {
        savedUser = AuthUser.fromJson(
          jsonDecode(rawUser) as Map<String, dynamic>,
        );
      } catch (_) {}
    }

    state = AppSettingsState(
      apiBaseUrl: prefs.getString(_kBaseUrl) ?? ApiConfig.defaultBaseUrl,
      dailyGoal: prefs.getInt(_kDailyGoal) ?? 20,
      preferredLevel: normalizeJlptLevel(prefs.getString(_kPreferredLevel)),
      showFurigana: prefs.getBool(_kFurigana) ?? true,
      showRomaji: prefs.getBool(_kRomaji) ?? true,
      darkMode: prefs.getBool(_kDarkMode) ?? false,
      bonusXp: prefs.getInt(_kBonusXp) ?? 0,
      pinnedItems: prefs.getStringList(_kPinnedItems) ?? kDefaultPinnedItems,
      token: token,
      user: savedUser,
      lastSyncedAt: prefs.getString(_kLastSync),
      googleClientId: ApiConfig.googleServerClientId.isNotEmpty
          ? ApiConfig.googleServerClientId
          : null,
    );
    _fetchGoogleConfig();
  }

  Future<void> _fetchGoogleConfig() async {
    try {
      final providers = await ref
          .read(apiClientProvider)
          .fetchAuthProviders(state.apiBaseUrl);
      if (providers.googleEnabled &&
          providers.googleClientId != null &&
          providers.googleClientId!.isNotEmpty) {
        state = state.copyWith(googleClientId: providers.googleClientId);
      }
    } catch (_) {}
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
        final updated = await ref
            .read(apiClientProvider)
            .updateProfile(
              baseUrl: state.apiBaseUrl,
              token: state.token!,
              dailyGoal: goal,
            );
        await _persistAuth(state.token!, updated);
      } catch (_) {}
    }
  }

  Future<void> setPreferredLevel(String level) async {
    final normalized = normalizeJlptLevel(level);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kPreferredLevel, normalized);
    state = state.copyWith(preferredLevel: normalized);
    if (state.isLoggedIn) {
      try {
        final updated = await ref
            .read(apiClientProvider)
            .updateProfile(
              baseUrl: state.apiBaseUrl,
              token: state.token!,
              preferredLevel: normalized,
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

  Future<void> addBonusXp(int delta) async {
    if (delta <= 0) return;
    final prefs = await SharedPreferences.getInstance();
    final next = state.bonusXp + delta;
    await prefs.setInt(_kBonusXp, next);
    state = state.copyWith(bonusXp: next);
  }

  Future<void> togglePin(String pinId) async {
    final current = [...state.pinnedItems];
    if (current.contains(pinId)) {
      current.remove(pinId);
    } else {
      current.add(pinId);
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_kPinnedItems, current);
    state = state.copyWith(pinnedItems: current);
  }

  Future<void> toggleDarkMode(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kDarkMode, value);
    state = state.copyWith(darkMode: value);
  }

  Future<void> login(String email, String password) async {
    final result = await ref
        .read(apiClientProvider)
        .login(baseUrl: state.apiBaseUrl, email: email, password: password);
    await _persistAuth(result.token, result.user);
    await syncNow();
  }

  Future<void> register(String name, String email, String password) async {
    final result = await ref
        .read(apiClientProvider)
        .register(
          baseUrl: state.apiBaseUrl,
          name: name,
          email: email,
          password: password,
          dailyGoal: state.dailyGoal,
        );
    await _persistAuth(result.token, result.user);
    await syncNow();
  }

  Future<void> loginWithGoogle() async {
    var serverClientId = state.googleClientId;
    if (serverClientId == null || serverClientId.isEmpty) {
      final providers = await ref
          .read(apiClientProvider)
          .fetchAuthProviders(state.apiBaseUrl);
      if (!providers.googleEnabled ||
          providers.googleClientId == null ||
          providers.googleClientId!.isEmpty) {
        throw ApiException('Đăng nhập Google hiện chưa được kích hoạt.');
      }
      serverClientId = providers.googleClientId;
      state = state.copyWith(googleClientId: serverClientId);
    }

    final googleSignIn = GoogleSignIn(
      scopes: const ['email', 'profile'],
      serverClientId: serverClientId,
    );

    final account = await googleSignIn.signIn();
    if (account == null) {
      throw ApiException('Đã hủy đăng nhập Google.');
    }

    final auth = await account.authentication;
    final idToken = auth.idToken;
    if (idToken == null || idToken.isEmpty) {
      throw ApiException('Không lấy được mã xác thực từ Google.');
    }

    final result = await ref
        .read(apiClientProvider)
        .googleLogin(baseUrl: state.apiBaseUrl, idToken: idToken);
    await _persistAuth(result.token, result.user);
    await syncNow();
  }

  Future<void> logout() async {
    if (state.token != null && state.token!.isNotEmpty) {
      try {
        await ref
            .read(apiClientProvider)
            .logout(baseUrl: state.apiBaseUrl, token: state.token!);
      } catch (_) {}
    }
    try {
      await GoogleSignIn().signOut();
    } catch (_) {}
    final prefs = await SharedPreferences.getInstance();
    try {
      await _secureStorage.delete(key: _kToken);
    } catch (_) {}
    await prefs.remove(_kUser);
    await prefs.remove(_kLastSync);
    state = state.copyWith(clearAuth: true);
  }

  Future<String> sendVerificationLink() async {
    if (!state.isLoggedIn) throw ApiException('Vui lòng đăng nhập trước.');
    return ref
        .read(apiClientProvider)
        .sendVerificationLink(baseUrl: state.apiBaseUrl, token: state.token!);
  }

  Future<String> requestPasswordReset(String email) async {
    return ref
        .read(apiClientProvider)
        .sendPasswordResetLink(baseUrl: state.apiBaseUrl, email: email);
  }

  Future<void> deleteAccount() async {
    if (!state.isLoggedIn) throw ApiException('Vui lòng đăng nhập trước.');
    await ref
        .read(apiClientProvider)
        .deleteAccount(baseUrl: state.apiBaseUrl, token: state.token!);
    final prefs = await SharedPreferences.getInstance();
    try {
      await _secureStorage.delete(key: _kToken);
    } catch (_) {}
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
    late final Map<String, dynamic> response;
    try {
      response = await (() async {
        final cards = (payload['cards'] as List<dynamic>? ?? const []).toList();
        final logs = (payload['review_logs'] as List<dynamic>? ?? const [])
            .toList();
        final stats = (payload['daily_stats'] as List<dynamic>? ?? const [])
            .toList();
        final batchCount = [
          1,
          (cards.length / 200).ceil(),
          (logs.length / 300).ceil(),
          (stats.length / 90).ceil(),
        ].reduce((a, b) => a > b ? a : b);
        final totals = {'cards': 0, 'review_logs': 0, 'daily_stats': 0};
        Map<String, dynamic>? lastResponse;

        for (var index = 0; index < batchCount; index++) {
          final batch = <String, dynamic>{
            if (payload['since'] != null) 'since': payload['since'],
            'cards': cards.skip(index * 200).take(200).toList(),
            'review_logs': logs.skip(index * 300).take(300).toList(),
            'daily_stats': stats.skip(index * 90).take(90).toList(),
            if (index == 0) 'bonus_xp': state.bonusXp,
          };
          lastResponse = await api.syncSrs(
            baseUrl: state.apiBaseUrl,
            token: state.token!,
            payload: batch,
          );
          final accepted =
              lastResponse['accepted'] as Map<String, dynamic>? ?? const {};
          totals['cards'] =
              totals['cards']! + ((accepted['cards'] as num?)?.toInt() ?? 0);
          totals['review_logs'] =
              totals['review_logs']! +
              ((accepted['review_logs'] as num?)?.toInt() ?? 0);
          totals['daily_stats'] =
              totals['daily_stats']! +
              ((accepted['daily_stats'] as num?)?.toInt() ?? 0);
        }

        if (lastResponse == null) {
          throw ApiException('Không nhận được phản hồi đồng bộ.');
        }
        return {...lastResponse, 'accepted': totals};
      })();
    } on ApiException catch (exception) {
      if (exception.statusCode == 401) {
        await logout();
        throw ApiException(
          'Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại.',
          statusCode: 401,
        );
      }
      rethrow;
    }
    await db.applyServerSyncResponse(response, submittedPayload: payload);

    final serverTime =
        response['server_time'] as String? ??
        DateTime.now().toUtc().toIso8601String();
    final serverBonusXp = (response['bonus_xp'] as num?)?.toInt();
    final syncedBonusXp =
        serverBonusXp != null && serverBonusXp > state.bonusXp
            ? serverBonusXp
            : state.bonusXp;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kLastSync, serverTime);
    await prefs.setInt(_kBonusXp, syncedBonusXp);
    state = state.copyWith(lastSyncedAt: serverTime, bonusXp: syncedBonusXp);
    ref.invalidate(dashboardSummaryProvider);

    final accepted = response['accepted'] as Map<String, dynamic>? ?? const {};
    return 'Đã đồng bộ ${accepted['cards'] ?? 0} thẻ, ${accepted['review_logs'] ?? 0} lượt ôn.';
  }

  Future<String> refreshContentFromServer({String? level}) async {
    final api = ref.read(apiClientProvider);
    final db = ref.read(appDatabaseProvider);
    final bundle = await api.fetchContentBundle(state.apiBaseUrl, level: level);
    await db.seedFromLists(
      kanas: (bundle['kanas'] as List<dynamic>? ?? const [])
          .cast<Map<String, dynamic>>(),
      kanjis: (bundle['kanjis'] as List<dynamic>? ?? const [])
          .cast<Map<String, dynamic>>(),
      vocabularies: (bundle['vocabularies'] as List<dynamic>? ?? const [])
          .cast<Map<String, dynamic>>(),
      grammars: (bundle['grammars'] as List<dynamic>? ?? const [])
          .cast<Map<String, dynamic>>(),
      dialogues: (bundle['dialogues'] as List<dynamic>? ?? const [])
          .cast<Map<String, dynamic>>(),
    );
    ref.invalidate(dashboardSummaryProvider);
    ref.invalidate(levelCountsProvider);
    return level != null
        ? 'Đã cập nhật gói JLPT $level mới nhất.'
        : 'Đã cập nhật dữ liệu bài học mới nhất.';
  }

  Future<void> _persistAuth(String token, AuthUser user) async {
    final prefs = await SharedPreferences.getInstance();
    await _secureStorage.write(key: _kToken, value: token);
    await prefs.setString(
      _kUser,
      jsonEncode({
        'id': user.id,
        'name': user.name,
        'email': user.email,
        'email_verified': user.emailVerified,
        'avatar_url': user.avatarUrl,
        'daily_goal': user.dailyGoal,
        'preferred_level': user.preferredLevel,
      }),
    );
    final normalizedLevel = normalizeJlptLevel(user.preferredLevel);
    await prefs.setInt(_kDailyGoal, user.dailyGoal);
    await prefs.setString(_kPreferredLevel, normalizedLevel);
    state = state.copyWith(
      token: token,
      user: user,
      dailyGoal: user.dailyGoal,
      preferredLevel: normalizedLevel,
    );
  }
}

final appSettingsProvider =
    NotifierProvider<AppSettingsNotifier, AppSettingsState>(
      AppSettingsNotifier.new,
    );
