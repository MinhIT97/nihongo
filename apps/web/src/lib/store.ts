import grammarSeed from '../datasets/grammar_n5.json';
import kanaSeed from '../datasets/kana.json';
import kanjiSeed from '../datasets/kanji_n5.json';
import vocabSeed from '../datasets/vocab_n5.json';
import type {
  AuthUser,
  DailyStatRecord,
  GrammarItem,
  KanaItem,
  KanjiItem,
  ReviewLogRecord,
  SrsCardRecord,
  SrsItemType,
  VocabItem,
} from '../types/japanese';
import { initialScheduleState, scheduleSrs, type SrsRating, type SrsScheduleState } from './fsrs';

const KEYS = {
  cards: 'nf_srs_cards_v1',
  logs: 'nf_review_logs_v1',
  stats: 'nf_daily_stats_v1',
  settings: 'nf_settings_v1',
  content: 'nf_content_bundle_v1',
};

export interface AppSettings {
  dailyGoal: number;
  showFurigana: boolean;
  showRomaji: boolean;
  token: string | null;
  user: AuthUser | null;
  lastSyncedAt: string | null;
}

export interface ContentBundle {
  kanas: KanaItem[];
  kanjis: KanjiItem[];
  vocabularies: VocabItem[];
  grammars: GrammarItem[];
}

export interface DashboardSummary {
  totalVocab: number;
  totalKanji: number;
  totalKana: number;
  totalGrammar: number;
  dueVocabCount: number;
  dueKanjiCount: number;
  newVocabAvailable: number;
  masteredCount: number;
  todayReviews: number;
  streakDays: number;
  unsyncedChanges: number;
  recentDailyReviews: Record<string, number>;
}

export function formatLocalDate(dt: Date): string {
  const y = dt.getFullYear();
  const m = String(dt.getMonth() + 1).padStart(2, '0');
  const d = String(dt.getDate()).padStart(2, '0');
  return `${y}-${m}-${d}`;
}

function readJson<T>(key: string, fallback: T): T {
  try {
    const raw = localStorage.getItem(key);
    return raw ? (JSON.parse(raw) as T) : fallback;
  } catch {
    return fallback;
  }
}

function writeJson(key: string, value: unknown): void {
  localStorage.setItem(key, JSON.stringify(value));
}

export function loadContentBundle(): ContentBundle {
  const cached = readJson<ContentBundle | null>(KEYS.content, null);
  if (cached && cached.vocabularies?.length > 0) return cached;
  return {
    kanas: kanaSeed as KanaItem[],
    kanjis: kanjiSeed as KanjiItem[],
    vocabularies: vocabSeed as VocabItem[],
    grammars: grammarSeed as GrammarItem[],
  };
}

export function saveContentBundle(bundle: ContentBundle): void {
  writeJson(KEYS.content, bundle);
}

export function loadSettings(): AppSettings {
  return readJson<AppSettings>(KEYS.settings, {
    dailyGoal: 20,
    showFurigana: true,
    showRomaji: true,
    token: null,
    user: null,
    lastSyncedAt: null,
  });
}

export function saveSettings(settings: AppSettings): void {
  writeJson(KEYS.settings, { ...settings, token: null });
}

export function loadSrsCards(): Record<string, SrsCardRecord> {
  return readJson<Record<string, SrsCardRecord>>(KEYS.cards, {});
}

export function loadReviewLogs(): ReviewLogRecord[] {
  return readJson<ReviewLogRecord[]>(KEYS.logs, []);
}

export function loadDailyStats(): Record<string, DailyStatRecord> {
  return readJson<Record<string, DailyStatRecord>>(KEYS.stats, {});
}

export function cardKey(itemType: SrsItemType, itemId: string): string {
  return `${itemType}:${itemId}`;
}

export function recordCardReview(params: {
  itemType: SrsItemType;
  itemId: string;
  currentState: SrsScheduleState;
  rating: SrsRating;
  studySeconds?: number;
  now?: Date;
}): SrsScheduleState {
  const reviewTime = params.now ?? new Date();
  const next = scheduleSrs(params.currentState, params.rating, reviewTime);
  const cards = loadSrsCards();
  const key = cardKey(params.itemType, params.itemId);

  cards[key] = {
    item_type: params.itemType,
    item_id: params.itemId,
    state: next.state,
    stability: next.stability,
    difficulty: next.difficulty,
    elapsed_days: next.elapsed_days,
    scheduled_days: next.scheduled_days,
    reps: next.reps,
    lapses: next.lapses,
    due_at: next.due_at,
    last_reviewed_at: next.last_reviewed_at,
    client_updated_at: reviewTime.toISOString(),
    is_dirty: true,
  };
  writeJson(KEYS.cards, cards);

  const logs = loadReviewLogs();
  const uuid =
    typeof crypto !== 'undefined' && 'randomUUID' in crypto
      ? crypto.randomUUID()
      : `web-${reviewTime.getTime()}-${Math.random().toString(36).slice(2, 9)}`;

  logs.push({
    item_type: params.itemType,
    item_id: params.itemId,
    rating: params.rating,
    state_before: params.currentState.state,
    state_after: next.state,
    stability_after: next.stability,
    difficulty_after: next.difficulty,
    scheduled_days: next.scheduled_days,
    client_log_uuid: uuid,
    study_date: formatLocalDate(reviewTime),
    reviewed_at: reviewTime.toISOString(),
    is_synced: false,
  });
  writeJson(KEYS.logs, logs);

  const stats = loadDailyStats();
  const dateStr = formatLocalDate(reviewTime);
  const prev = stats[dateStr];
  const isNew = params.currentState.reps === 0;
  const isCorrect = params.rating !== 1;

  stats[dateStr] = {
    study_date: dateStr,
    reviews_count: (prev?.reviews_count ?? 0) + 1,
    new_cards_count: (prev?.new_cards_count ?? 0) + (isNew ? 1 : 0),
    correct_count: (prev?.correct_count ?? 0) + (isCorrect ? 1 : 0),
    study_seconds: (prev?.study_seconds ?? 0) + (params.studySeconds ?? 6),
    client_updated_at: reviewTime.toISOString(),
    is_dirty: true,
  };
  writeJson(KEYS.stats, stats);

  return next;
}

export function buildStudyQueue(params: {
  content: ContentBundle;
  itemType: 'vocab' | 'kanji';
  newLimit?: number;
  lessonNumber?: number | null;
}) {
  const now = Date.now();
  const cards = loadSrsCards();
  const newLimit = params.newLimit ?? 10;
  const due: Array<{
    itemType: 'vocab' | 'kanji';
    itemId: string;
    scheduleState: SrsScheduleState;
    vocab?: VocabItem;
    kanji?: KanjiItem;
  }> = [];
  const fresh: typeof due = [];

  if (params.itemType === 'vocab') {
    const items = params.lessonNumber
      ? params.content.vocabularies.filter((v) => v.lesson_number === params.lessonNumber)
      : params.content.vocabularies;

    for (const v of items) {
      const existing = cards[cardKey('vocab', v.id)];
      if (!existing) {
        if (fresh.length < newLimit) {
          fresh.push({ itemType: 'vocab', itemId: v.id, scheduleState: initialScheduleState(), vocab: v });
        }
      } else if (!existing.due_at || new Date(existing.due_at).getTime() <= now) {
        due.push({
          itemType: 'vocab',
          itemId: v.id,
          scheduleState: existing,
          vocab: v,
        });
      }
    }
  } else {
    for (const k of params.content.kanjis) {
      const existing = cards[cardKey('kanji', k.id)];
      if (!existing) {
        if (fresh.length < newLimit) {
          fresh.push({ itemType: 'kanji', itemId: k.id, scheduleState: initialScheduleState(), kanji: k });
        }
      } else if (!existing.due_at || new Date(existing.due_at).getTime() <= now) {
        due.push({
          itemType: 'kanji',
          itemId: k.id,
          scheduleState: existing,
          kanji: k,
        });
      }
    }
  }

  return [...due, ...fresh];
}

export function buildPendingSyncPayload(since?: string | null) {
  const cards = Object.values(loadSrsCards()).filter((c) => c.is_dirty);
  const logs = loadReviewLogs()
    .filter((l) => !l.is_synced)
    .map((log) => ({
      ...log,
      study_date: log.study_date || formatLocalDate(new Date(log.reviewed_at)),
    }));
  const stats = Object.values(loadDailyStats()).filter((s) => s.is_dirty);

  return {
    ...(since ? { since } : {}),
    cards,
    review_logs: logs,
    daily_stats: stats,
  };
}

export function applyServerSyncResponse(response: {
  cards: SrsCardRecord[];
  daily_stats: DailyStatRecord[];
}, submittedPayload: ReturnType<typeof buildPendingSyncPayload>) {
  const cards = loadSrsCards();
  const submittedCards = new Map(
    submittedPayload.cards.map((card) => [cardKey(card.item_type, card.item_id), card.client_updated_at])
  );
  for (const [key, submittedUpdatedAt] of submittedCards) {
    const localCard = cards[key];
    if (localCard?.client_updated_at === submittedUpdatedAt) {
      cards[key] = { ...localCard, is_dirty: false };
    }
  }
  for (const serverCard of response.cards ?? []) {
    const key = cardKey(serverCard.item_type, serverCard.item_id);
    const localCard = cards[key];
    if (
      localCard &&
      Date.parse(localCard.client_updated_at) > Date.parse(serverCard.client_updated_at || '')
    ) {
      continue;
    }
    cards[key] = {
      ...serverCard,
      client_updated_at: serverCard.client_updated_at || new Date().toISOString(),
      is_dirty: false,
    };
  }
  writeJson(KEYS.cards, cards);

  const submittedLogIds = new Set(submittedPayload.review_logs.map((log) => log.client_log_uuid));
  const logs = loadReviewLogs().map((log) =>
    submittedLogIds.has(log.client_log_uuid) ? { ...log, is_synced: true } : log
  );
  writeJson(KEYS.logs, logs);

  const stats = loadDailyStats();
  const submittedStats = new Map(
    submittedPayload.daily_stats.map((stat) => [stat.study_date, stat.client_updated_at])
  );
  for (const [date, submittedUpdatedAt] of submittedStats) {
    const localStat = stats[date];
    if (localStat?.client_updated_at === submittedUpdatedAt) {
      stats[date] = { ...localStat, is_dirty: false };
    }
  }
  for (const s of response.daily_stats ?? []) {
    const dateStr = s.study_date.split('T')[0];
    const localStat = stats[dateStr];
    if (
      localStat &&
      Date.parse(localStat.client_updated_at) > Date.parse(s.client_updated_at || '')
    ) {
      continue;
    }
    stats[dateStr] = {
      ...s,
      study_date: dateStr,
      client_updated_at: s.client_updated_at || new Date().toISOString(),
      is_dirty: false,
    };
  }
  writeJson(KEYS.stats, stats);
}

export function computeDashboardSummary(content: ContentBundle): DashboardSummary {
  const now = Date.now();
  const today = formatLocalDate(new Date());
  const cards = Object.values(loadSrsCards());
  const logs = loadReviewLogs();
  const stats = loadDailyStats();

  const vocabCards = cards.filter((c) => c.item_type === 'vocab');
  const kanjiCards = cards.filter((c) => c.item_type === 'kanji');

  const dueVocabCount = vocabCards.filter((c) => !c.due_at || new Date(c.due_at).getTime() <= now).length;
  const dueKanjiCount = kanjiCards.filter((c) => !c.due_at || new Date(c.due_at).getTime() <= now).length;
  const masteredCount = cards.filter((c) => c.state === 'review' && c.scheduled_days >= 7).length;

  const recentDailyReviews: Record<string, number> = {};
  for (const [d, row] of Object.entries(stats)) {
    recentDailyReviews[d] = row.reviews_count;
  }

  let streakDays = 0;
  const cursor = new Date();
  if ((recentDailyReviews[formatLocalDate(cursor)] ?? 0) === 0) {
    cursor.setDate(cursor.getDate() - 1);
  }
  while ((recentDailyReviews[formatLocalDate(cursor)] ?? 0) > 0) {
    streakDays += 1;
    cursor.setDate(cursor.getDate() - 1);
  }

  const dirtyCards = cards.filter((c) => c.is_dirty).length;
  const unsyncedLogs = logs.filter((l) => !l.is_synced).length;
  const dirtyStats = Object.values(stats).filter((s) => s.is_dirty).length;

  return {
    totalVocab: content.vocabularies.length,
    totalKanji: content.kanjis.length,
    totalKana: content.kanas.length,
    totalGrammar: content.grammars.length,
    dueVocabCount,
    dueKanjiCount,
    newVocabAvailable: Math.max(0, content.vocabularies.length - vocabCards.length),
    masteredCount,
    todayReviews: recentDailyReviews[today] ?? 0,
    streakDays,
    unsyncedChanges: dirtyCards + unsyncedLogs + dirtyStats,
    recentDailyReviews,
  };
}

export function resetAllLocalProgress(): void {
  localStorage.removeItem(KEYS.cards);
  localStorage.removeItem(KEYS.logs);
  localStorage.removeItem(KEYS.stats);
}
