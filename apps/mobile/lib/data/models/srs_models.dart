import '../../core/srs/fsrs_scheduler.dart';

class SrsCardRecord {
  const SrsCardRecord({
    required this.itemType,
    required this.itemId,
    required this.state,
    required this.stability,
    required this.difficulty,
    required this.elapsedDays,
    required this.scheduledDays,
    required this.reps,
    required this.lapses,
    required this.dueAt,
    required this.lastReviewedAt,
    required this.clientUpdatedAt,
    this.isDirty = false,
  });

  factory SrsCardRecord.fromDb(Map<String, dynamic> row) {
    return SrsCardRecord(
      itemType: row['item_type'] as String,
      itemId: row['item_id'] as String,
      state: row['state'] as String,
      stability: (row['stability'] as num).toDouble(),
      difficulty: (row['difficulty'] as num).toDouble(),
      elapsedDays: (row['elapsed_days'] as num).toInt(),
      scheduledDays: (row['scheduled_days'] as num).toInt(),
      reps: (row['reps'] as num).toInt(),
      lapses: (row['lapses'] as num).toInt(),
      dueAt: row['due_at'] != null
          ? DateTime.tryParse(row['due_at'] as String)
          : null,
      lastReviewedAt: row['last_reviewed_at'] != null
          ? DateTime.tryParse(row['last_reviewed_at'] as String)
          : null,
      clientUpdatedAt: DateTime.parse(row['client_updated_at'] as String),
      isDirty: ((row['is_dirty'] as num?)?.toInt() ?? 0) == 1,
    );
  }

  final String itemType;
  final String itemId;
  final String state;
  final double stability;
  final double difficulty;
  final int elapsedDays;
  final int scheduledDays;
  final int reps;
  final int lapses;
  final DateTime? dueAt;
  final DateTime? lastReviewedAt;
  final DateTime clientUpdatedAt;
  final bool isDirty;

  SrsScheduleState toScheduleState() => SrsScheduleState(
    state: state,
    stability: stability,
    difficulty: difficulty,
    elapsedDays: elapsedDays,
    scheduledDays: scheduledDays,
    reps: reps,
    lapses: lapses,
    dueAt: dueAt,
    lastReviewedAt: lastReviewedAt,
  );

  Map<String, dynamic> toApiJson() => {
    'item_type': itemType,
    'item_id': itemId,
    'state': state,
    'stability': stability,
    'difficulty': difficulty,
    'elapsed_days': elapsedDays,
    'scheduled_days': scheduledDays,
    'reps': reps,
    'lapses': lapses,
    'due_at': dueAt?.toUtc().toIso8601String(),
    'last_reviewed_at': lastReviewedAt?.toUtc().toIso8601String(),
    'client_updated_at': clientUpdatedAt.toUtc().toIso8601String(),
  };
}

class ReviewLogRecord {
  const ReviewLogRecord({
    required this.itemType,
    required this.itemId,
    required this.rating,
    required this.stateBefore,
    required this.stateAfter,
    required this.stabilityAfter,
    required this.difficultyAfter,
    required this.scheduledDays,
    required this.clientLogUuid,
    required this.studyDate,
    required this.reviewedAt,
    this.isSynced = false,
  });

  factory ReviewLogRecord.fromDb(Map<String, dynamic> row) {
    return ReviewLogRecord(
      itemType: row['item_type'] as String,
      itemId: row['item_id'] as String,
      rating: (row['rating'] as num).toInt(),
      stateBefore: row['state_before'] as String,
      stateAfter: row['state_after'] as String,
      stabilityAfter: (row['stability_after'] as num).toDouble(),
      difficultyAfter: (row['difficulty_after'] as num).toDouble(),
      scheduledDays: (row['scheduled_days'] as num).toInt(),
      clientLogUuid: row['client_log_uuid'] as String,
      studyDate: row['study_date'] as String,
      reviewedAt: DateTime.parse(row['reviewed_at'] as String),
      isSynced: ((row['is_synced'] as num?)?.toInt() ?? 0) == 1,
    );
  }

  final String itemType;
  final String itemId;
  final int rating;
  final String stateBefore;
  final String stateAfter;
  final double stabilityAfter;
  final double difficultyAfter;
  final int scheduledDays;
  final String clientLogUuid;
  final String studyDate;
  final DateTime reviewedAt;
  final bool isSynced;

  Map<String, dynamic> toApiJson() => {
    'item_type': itemType,
    'item_id': itemId,
    'rating': rating,
    'state_before': stateBefore,
    'state_after': stateAfter,
    'stability_after': stabilityAfter,
    'difficulty_after': difficultyAfter,
    'scheduled_days': scheduledDays,
    'client_log_uuid': clientLogUuid,
    'study_date': studyDate,
    'reviewed_at': reviewedAt.toUtc().toIso8601String(),
  };
}

class DailyStatRecord {
  const DailyStatRecord({
    required this.studyDate,
    required this.reviewsCount,
    required this.newCardsCount,
    required this.correctCount,
    required this.studySeconds,
    required this.clientUpdatedAt,
    this.isDirty = false,
  });

  factory DailyStatRecord.fromDb(Map<String, dynamic> row) {
    return DailyStatRecord(
      studyDate: row['study_date'] as String,
      reviewsCount: (row['reviews_count'] as num).toInt(),
      newCardsCount: (row['new_cards_count'] as num).toInt(),
      correctCount: (row['correct_count'] as num).toInt(),
      studySeconds: (row['study_seconds'] as num).toInt(),
      clientUpdatedAt: DateTime.parse(row['client_updated_at'] as String),
      isDirty: ((row['is_dirty'] as num?)?.toInt() ?? 0) == 1,
    );
  }

  final String studyDate; // yyyy-MM-dd
  final int reviewsCount;
  final int newCardsCount;
  final int correctCount;
  final int studySeconds;
  final DateTime clientUpdatedAt;
  final bool isDirty;

  Map<String, dynamic> toApiJson() => {
    'study_date': studyDate,
    'reviews_count': reviewsCount,
    'new_cards_count': newCardsCount,
    'correct_count': correctCount,
    'study_seconds': studySeconds,
    'client_updated_at': clientUpdatedAt.toUtc().toIso8601String(),
  };
}

class StudyDashboardSummary {
  const StudyDashboardSummary({
    required this.totalVocab,
    required this.totalKanji,
    required this.totalKana,
    required this.totalGrammar,
    required this.dueVocabCount,
    required this.dueKanjiCount,
    this.weakCount = 0,
    required this.newVocabAvailable,
    required this.masteredCount,
    required this.todayReviews,
    required this.streakDays,
    required this.unsyncedChanges,
    this.recentDailyReviews = const {},
  });

  final int totalVocab;
  final int totalKanji;
  final int totalKana;
  final int totalGrammar;
  final int dueVocabCount;
  final int dueKanjiCount;
  final int weakCount;
  final int newVocabAvailable;
  final int masteredCount;
  final int todayReviews;
  final int streakDays;
  final int unsyncedChanges;
  final Map<String, int> recentDailyReviews;

  int get totalDueCount => dueVocabCount + dueKanjiCount;
}

class AuthUser {
  const AuthUser({
    required this.id,
    required this.name,
    required this.email,
    required this.dailyGoal,
    required this.preferredLevel,
    this.avatarUrl,
    this.emailVerified = false,
  });

  factory AuthUser.fromJson(Map<String, dynamic> json) {
    return AuthUser(
      id: (json['id'] as num).toInt(),
      name: json['name'] as String,
      email: json['email'] as String,
      avatarUrl: json['avatar_url'] as String?,
      dailyGoal: (json['daily_goal'] as num?)?.toInt() ?? 20,
      preferredLevel: json['preferred_level'] as String? ?? 'N5',
      emailVerified: json['email_verified'] as bool? ?? false,
    );
  }

  final int id;
  final String name;
  final String email;
  final String? avatarUrl;
  final bool emailVerified;
  final int dailyGoal;
  final String preferredLevel;
}
