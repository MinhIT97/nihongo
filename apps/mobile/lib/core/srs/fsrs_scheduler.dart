import 'dart:math';

enum SrsRating {
  again(1, 'Quên'),
  hard(2, 'Khó'),
  good(3, 'Nhớ'),
  easy(4, 'Rất dễ');

  const SrsRating(this.value, this.label);
  final int value;
  final String label;
}

class SrsScheduleState {
  const SrsScheduleState({
    required this.state,
    required this.stability,
    required this.difficulty,
    required this.elapsedDays,
    required this.scheduledDays,
    required this.reps,
    required this.lapses,
    required this.dueAt,
    required this.lastReviewedAt,
  });

  factory SrsScheduleState.initial() {
    return const SrsScheduleState(
      state: 'new',
      stability: 0,
      difficulty: 5.0,
      elapsedDays: 0,
      scheduledDays: 0,
      reps: 0,
      lapses: 0,
      dueAt: null,
      lastReviewedAt: null,
    );
  }

  final String state; // new | learning | review | relearning
  final double stability;
  final double difficulty;
  final int elapsedDays;
  final int scheduledDays;
  final int reps;
  final int lapses;
  final DateTime? dueAt;
  final DateTime? lastReviewedAt;
}

/// Bộ lập lịch lặp lại ngắt quãng (FSRS-inspired) chạy offline trên thiết bị.
class FsrsScheduler {
  const FsrsScheduler();

  static const double _initialStabilityAgain = 0.4;
  static const double _initialStabilityHard = 1.0;
  static const double _initialStabilityGood = 2.5;
  static const double _initialStabilityEasy = 5.0;

  SrsScheduleState schedule(
    SrsScheduleState current,
    SrsRating rating, {
    DateTime? now,
  }) {
    final reviewTime = (now ?? DateTime.now()).toUtc();
    final elapsedDays = current.lastReviewedAt == null
        ? 0
        : max(0, reviewTime.difference(current.lastReviewedAt!).inDays);

    late final double nextStability;
    late final double nextDifficulty;
    late final String nextState;
    late final int nextScheduledDays;
    late final int nextLapses;
    late final DateTime nextDueAt;

    if (current.state == 'new' || current.reps == 0) {
      nextDifficulty = _clampDifficulty(
        switch (rating) {
          SrsRating.again => 7.2,
          SrsRating.hard => 6.0,
          SrsRating.good => 5.0,
          SrsRating.easy => 3.5,
        },
      );

      nextStability = switch (rating) {
        SrsRating.again => _initialStabilityAgain,
        SrsRating.hard => _initialStabilityHard,
        SrsRating.good => _initialStabilityGood,
        SrsRating.easy => _initialStabilityEasy,
      };

      if (rating == SrsRating.again) {
        nextState = 'learning';
        nextScheduledDays = 0;
        nextLapses = current.lapses + 1;
        nextDueAt = reviewTime.add(const Duration(minutes: 10));
      } else if (rating == SrsRating.hard) {
        nextState = 'learning';
        nextScheduledDays = 1;
        nextLapses = current.lapses;
        nextDueAt = reviewTime.add(const Duration(days: 1));
      } else {
        nextState = 'review';
        nextScheduledDays = max(1, nextStability.round());
        nextLapses = current.lapses;
        nextDueAt = reviewTime.add(Duration(days: nextScheduledDays));
      }
    } else if (rating == SrsRating.again) {
      nextDifficulty = _clampDifficulty(current.difficulty + 0.9);
      nextStability = max(0.5, current.stability * 0.45);
      nextState = 'relearning';
      nextScheduledDays = 0;
      nextLapses = current.lapses + 1;
      nextDueAt = reviewTime.add(const Duration(minutes: 10));
    } else {
      final difficultyDelta = switch (rating) {
        SrsRating.hard => 0.35,
        SrsRating.good => -0.15,
        SrsRating.easy => -0.55,
        SrsRating.again => 0.9,
      };
      nextDifficulty = _clampDifficulty(current.difficulty + difficultyDelta);

      final retrievabilityBonus = 1.0 + min(elapsedDays, 30) / max(current.stability * 4.0, 1.0);
      final ratingFactor = switch (rating) {
        SrsRating.hard => 1.25,
        SrsRating.good => 2.15 - (nextDifficulty - 5.0) * 0.08,
        SrsRating.easy => 2.85 - (nextDifficulty - 5.0) * 0.08,
        SrsRating.again => 0.45,
      };

      nextStability = max(1.0, current.stability * max(1.15, ratingFactor) * min(retrievabilityBonus, 1.4));
      nextState = 'review';
      nextScheduledDays = max(1, min(365, nextStability.round()));
      nextLapses = current.lapses;
      nextDueAt = reviewTime.add(Duration(days: nextScheduledDays));
    }

    return SrsScheduleState(
      state: nextState,
      stability: double.parse(nextStability.toStringAsFixed(2)),
      difficulty: double.parse(nextDifficulty.toStringAsFixed(2)),
      elapsedDays: elapsedDays,
      scheduledDays: nextScheduledDays,
      reps: current.reps + 1,
      lapses: nextLapses,
      dueAt: nextDueAt,
      lastReviewedAt: reviewTime,
    );
  }

  String previewIntervalLabel(SrsScheduleState current, SrsRating rating) {
    final next = schedule(current, rating);
    if (next.scheduledDays == 0) {
      return '10 phút';
    }
    if (next.scheduledDays == 1) {
      return '1 ngày';
    }
    if (next.scheduledDays < 30) {
      return '${next.scheduledDays} ngày';
    }
    final months = (next.scheduledDays / 30).round();
    return '$months tháng';
  }

  double _clampDifficulty(double value) => min(10.0, max(1.0, value));
}
