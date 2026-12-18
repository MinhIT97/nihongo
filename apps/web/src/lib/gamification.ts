import type { ContentBundle, DashboardSummary } from './store';
import { computeTopicSummaries, loadDailyStats } from './store';

const BONUS_XP_KEY = 'nf_bonus_xp_v1';

export interface RankTier {
  level: number;
  title: string;
  kanjiTitle: string;
  minXp: number;
  nextXp: number | null;
}

export const RANK_TIERS: RankTier[] = [
  { level: 1, title: 'Tập sự', kanjiTitle: '見習い', minXp: 0, nextXp: 200 },
  { level: 2, title: 'Hạ nhẫn', kanjiTitle: '下忍', minXp: 200, nextXp: 600 },
  { level: 3, title: 'Trung nhẫn', kanjiTitle: '中忍', minXp: 600, nextXp: 1500 },
  { level: 4, title: 'Thượng nhẫn', kanjiTitle: '上忍', minXp: 1500, nextXp: 3000 },
  { level: 5, title: 'Sư phụ', kanjiTitle: '達人', minXp: 3000, nextXp: null },
];

export interface HankoBadge {
  id: string;
  title: string;
  stampChar: string;
  description: string;
  unlocked: boolean;
  progressText: string;
}

export interface GamificationSnapshot {
  totalXp: number;
  srsXp: number;
  bonusXp: number;
  rank: RankTier;
  rankProgress: number;
  xpToNext: number;
  completedTopicsCount: number;
  badges: HankoBadge[];
}

export function loadBonusXp(): number {
  try {
    const raw = localStorage.getItem(BONUS_XP_KEY);
    const parsed = raw ? Number.parseInt(raw, 10) : 0;
    return Number.isFinite(parsed) && parsed > 0 ? parsed : 0;
  } catch {
    return 0;
  }
}

export function addBonusXp(delta: number): number {
  if (delta <= 0) return loadBonusXp();
  const next = loadBonusXp() + Math.round(delta);
  try {
    localStorage.setItem(BONUS_XP_KEY, String(next));
  } catch {
    // ignore storage quota errors
  }
  return next;
}

export function setBonusXpMax(serverXp: number): number {
  const current = loadBonusXp();
  const next = Math.max(current, Math.max(0, Math.round(serverXp)));
  if (next > current) {
    try {
      localStorage.setItem(BONUS_XP_KEY, String(next));
    } catch {
      // ignore
    }
  }
  return next;
}

export function resetBonusXp(): void {
  try {
    localStorage.removeItem(BONUS_XP_KEY);
  } catch {
    // ignore
  }
}

export function getRankForXp(xp: number): RankTier {
  let matched = RANK_TIERS[0];
  for (const tier of RANK_TIERS) {
    if (xp >= tier.minXp) {
      matched = tier;
    }
  }
  return matched;
}

export function computeGamificationSnapshot(
  content: ContentBundle,
  summary: DashboardSummary
): GamificationSnapshot {
  const stats = Object.values(loadDailyStats());
  let totalReviews = 0;
  let srsXp = 0;
  for (const row of stats) {
    const reviews = row.reviews_count ?? 0;
    const correct = Math.min(reviews, row.correct_count ?? 0);
    const lapsed = Math.max(0, reviews - correct);
    totalReviews += reviews;
    srsXp += correct * 12 + lapsed * 5;
  }

  const bonusXp = loadBonusXp();
  const totalXp = srsXp + bonusXp;
  const rank = getRankForXp(totalXp);
  const rankProgress = rank.nextXp
    ? Math.min(1, Math.max(0, (totalXp - rank.minXp) / (rank.nextXp - rank.minXp)))
    : 1;
  const xpToNext = rank.nextXp ? Math.max(0, rank.nextXp - totalXp) : 0;

  const vocabTopics = computeTopicSummaries(content, 'vocab');
  const kanjiTopics = computeTopicSummaries(content, 'kanji');
  const completedTopicsCount = [...vocabTopics, ...kanjiTopics].filter(
    (t) => t.totalCount > 0 && t.startedCount >= t.totalCount
  ).length;

  const badges: HankoBadge[] = [
    {
      id: 'first_step',
      title: 'Khởi hành',
      stampChar: '初',
      description: 'Hoàn thành lượt ôn tập SRS đầu tiên',
      unlocked: totalReviews >= 1,
      progressText: `${Math.min(totalReviews, 1)}/1 thẻ`,
    },
    {
      id: 'streak_3',
      title: 'Giữ lửa',
      stampChar: '火',
      description: 'Duy trì chuỗi học 3 ngày liên tiếp',
      unlocked: summary.streakDays >= 3,
      progressText: `${Math.min(summary.streakDays, 3)}/3 ngày`,
    },
    {
      id: 'streak_7',
      title: 'Bền bỉ',
      stampChar: '七',
      description: 'Duy trì chuỗi học 7 ngày liên tiếp',
      unlocked: summary.streakDays >= 7,
      progressText: `${Math.min(summary.streakDays, 7)}/7 ngày`,
    },
    {
      id: 'master_25',
      title: 'Tinh thông',
      stampChar: '極',
      description: 'Thuộc vững từ 25 thẻ SRS trở lên',
      unlocked: summary.masteredCount >= 25,
      progressText: `${Math.min(summary.masteredCount, 25)}/25 thẻ`,
    },
    {
      id: 'topic_1',
      title: 'Trọn chủ đề',
      stampChar: '満',
      description: 'Học qua toàn bộ 1 chủ đề Từ vựng hoặc Kanji',
      unlocked: completedTopicsCount >= 1,
      progressText: `${Math.min(completedTopicsCount, 1)}/1 chủ đề`,
    },
    {
      id: 'topic_3',
      title: 'Bậc thầy',
      stampChar: '達',
      description: 'Hoàn thành từ 3 chủ đề trở lên',
      unlocked: completedTopicsCount >= 3,
      progressText: `${Math.min(completedTopicsCount, 3)}/3 chủ đề`,
    },
  ];

  return {
    totalXp,
    srsXp,
    bonusXp,
    rank,
    rankProgress,
    xpToNext,
    completedTopicsCount,
    badges,
  };
}

export function playFeedbackTone(kind: 'correct' | 'wrong' | 'combo' | 'finish'): void {
  if (typeof window === 'undefined') return;
  try {
    const AudioCtx = window.AudioContext || (window as unknown as { webkitAudioContext?: typeof AudioContext }).webkitAudioContext;
    if (!AudioCtx) return;
    const ctx = new AudioCtx();
    const now = ctx.currentTime;

    const playNote = (freq: number, start: number, duration: number, type: OscillatorType = 'sine', gainVal = 0.08) => {
      const osc = ctx.createOscillator();
      const gain = ctx.createGain();
      osc.type = type;
      osc.frequency.setValueAtTime(freq, now + start);
      gain.gain.setValueAtTime(gainVal, now + start);
      gain.gain.exponentialRampToValueAtTime(0.001, now + start + duration);
      osc.connect(gain);
      gain.connect(ctx.destination);
      osc.start(now + start);
      osc.stop(now + start + duration);
    };

    if (kind === 'correct') {
      playNote(587.33, 0, 0.09);
      playNote(880, 0.07, 0.14);
    } else if (kind === 'combo') {
      playNote(659.25, 0, 0.08);
      playNote(783.99, 0.06, 0.08);
      playNote(1046.5, 0.12, 0.18);
    } else if (kind === 'finish') {
      playNote(523.25, 0, 0.1);
      playNote(659.25, 0.09, 0.1);
      playNote(783.99, 0.18, 0.12);
      playNote(1046.5, 0.28, 0.24);
    } else {
      playNote(240, 0, 0.14, 'triangle', 0.09);
      playNote(185, 0.1, 0.16, 'triangle', 0.07);
    }

    window.setTimeout(() => {
      void ctx.close().catch(() => {});
    }, 800);
  } catch {
    // Web Audio unavailable or blocked by autoplay policy
  }
}

export function splitSentenceChunks(ja: string, explicitChunks?: string[]): string[] {
  if (explicitChunks && explicitChunks.length >= 2) {
    return explicitChunks;
  }
  const parts = ja
    .split(/(?<=[はがをにへでとやも、。？])/u)
    .map((p) => p.trim())
    .filter(Boolean);
  return parts.length >= 2 ? parts : ja.split('');
}
