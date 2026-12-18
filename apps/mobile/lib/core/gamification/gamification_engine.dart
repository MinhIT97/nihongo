class RankTier {
  const RankTier({
    required this.level,
    required this.title,
    required this.kanjiTitle,
    required this.minXp,
    this.nextXp,
  });

  final int level;
  final String title;
  final String kanjiTitle;
  final int minXp;
  final int? nextXp;
}

const List<RankTier> kRankTiers = [
  RankTier(level: 1, title: 'Tập sự', kanjiTitle: '見習い', minXp: 0, nextXp: 200),
  RankTier(level: 2, title: 'Hạ nhẫn', kanjiTitle: '下忍', minXp: 200, nextXp: 600),
  RankTier(level: 3, title: 'Trung nhẫn', kanjiTitle: '中忍', minXp: 600, nextXp: 1500),
  RankTier(level: 4, title: 'Thượng nhẫn', kanjiTitle: '上忍', minXp: 1500, nextXp: 3000),
  RankTier(level: 5, title: 'Sư phụ', kanjiTitle: '達人', minXp: 3000, nextXp: null),
];

class HankoBadge {
  const HankoBadge({
    required this.id,
    required this.title,
    required this.stampChar,
    required this.description,
    required this.unlocked,
    required this.progressText,
  });

  final String id;
  final String title;
  final String stampChar;
  final String description;
  final bool unlocked;
  final String progressText;
}

class GamificationSnapshot {
  const GamificationSnapshot({
    required this.totalXp,
    required this.srsXp,
    required this.bonusXp,
    required this.rank,
    required this.rankProgress,
    required this.xpToNext,
    required this.completedTopicsCount,
    required this.badges,
  });

  final int totalXp;
  final int srsXp;
  final int bonusXp;
  final RankTier rank;
  final double rankProgress;
  final int xpToNext;
  final int completedTopicsCount;
  final List<HankoBadge> badges;

  static RankTier rankForXp(int xp) {
    var matched = kRankTiers.first;
    for (final tier in kRankTiers) {
      if (xp >= tier.minXp) {
        matched = tier;
      }
    }
    return matched;
  }
}
