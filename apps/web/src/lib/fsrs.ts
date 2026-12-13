import type { SrsCardStateName } from '../types/japanese';

export type SrsRating = 1 | 2 | 3 | 4;

export const SRS_RATINGS: Array<{
  value: SrsRating;
  label: string;
  colorClass: string;
}> = [
  { value: 1, label: 'Quên', colorClass: 'bg-[#D94E41]/12 text-[#D94E41] border-[#D94E41]/30 hover:bg-[#D94E41]/20' },
  { value: 2, label: 'Khó', colorClass: 'bg-[#E09F3E]/12 text-[#B87A1E] border-[#E09F3E]/35 hover:bg-[#E09F3E]/20' },
  { value: 3, label: 'Nhớ', colorClass: 'bg-[#237A57]/12 text-[#237A57] border-[#237A57]/30 hover:bg-[#237A57]/20' },
  { value: 4, label: 'Rất dễ', colorClass: 'bg-[#14213D]/10 text-[#14213D] border-[#14213D]/25 hover:bg-[#14213D]/18' },
];

export interface SrsScheduleState {
  state: SrsCardStateName;
  stability: number;
  difficulty: number;
  elapsed_days: number;
  scheduled_days: number;
  reps: number;
  lapses: number;
  due_at: string | null;
  last_reviewed_at: string | null;
}

export function initialScheduleState(): SrsScheduleState {
  return {
    state: 'new',
    stability: 0,
    difficulty: 5.0,
    elapsed_days: 0,
    scheduled_days: 0,
    reps: 0,
    lapses: 0,
    due_at: null,
    last_reviewed_at: null,
  };
}

function clampDifficulty(v: number): number {
  return Math.min(10, Math.max(1, v));
}

export function scheduleSrs(
  current: SrsScheduleState,
  rating: SrsRating,
  now: Date = new Date()
): SrsScheduleState {
  const reviewTime = new Date(now.getTime());
  const elapsedDays = current.last_reviewed_at
    ? Math.max(0, Math.floor((reviewTime.getTime() - new Date(current.last_reviewed_at).getTime()) / 86400000))
    : 0;

  let nextStability = 0;
  let nextDifficulty = 5.0;
  let nextState: SrsCardStateName = 'new';
  let nextScheduledDays = 0;
  let nextLapses = current.lapses;
  let nextDueAt: Date;

  if (current.state === 'new' || current.reps === 0) {
    nextDifficulty = clampDifficulty(
      rating === 1 ? 7.2 : rating === 2 ? 6.0 : rating === 3 ? 5.0 : 3.5
    );
    nextStability = rating === 1 ? 0.4 : rating === 2 ? 1.0 : rating === 3 ? 2.5 : 5.0;

    if (rating === 1) {
      nextState = 'learning';
      nextScheduledDays = 0;
      nextLapses += 1;
      nextDueAt = new Date(reviewTime.getTime() + 10 * 60000);
    } else if (rating === 2) {
      nextState = 'learning';
      nextScheduledDays = 1;
      nextDueAt = new Date(reviewTime.getTime() + 86400000);
    } else {
      nextState = 'review';
      nextScheduledDays = Math.max(1, Math.round(nextStability));
      nextDueAt = new Date(reviewTime.getTime() + nextScheduledDays * 86400000);
    }
  } else if (rating === 1) {
    nextDifficulty = clampDifficulty(current.difficulty + 0.9);
    nextStability = Math.max(0.5, current.stability * 0.45);
    nextState = 'relearning';
    nextScheduledDays = 0;
    nextLapses += 1;
    nextDueAt = new Date(reviewTime.getTime() + 10 * 60000);
  } else {
    const delta = rating === 2 ? 0.35 : rating === 3 ? -0.15 : -0.55;
    nextDifficulty = clampDifficulty(current.difficulty + delta);

    const retrievabilityBonus = 1.0 + Math.min(elapsedDays, 30) / Math.max(current.stability * 4.0, 1.0);
    const ratingFactor =
      rating === 2
        ? 1.25
        : rating === 3
          ? 2.15 - (nextDifficulty - 5.0) * 0.08
          : 2.85 - (nextDifficulty - 5.0) * 0.08;

    nextStability = Math.max(
      1.0,
      current.stability * Math.max(1.15, ratingFactor) * Math.min(retrievabilityBonus, 1.4)
    );
    nextState = 'review';
    nextScheduledDays = Math.max(1, Math.min(365, Math.round(nextStability)));
    nextDueAt = new Date(reviewTime.getTime() + nextScheduledDays * 86400000);
  }

  return {
    state: nextState,
    stability: Number(nextStability.toFixed(2)),
    difficulty: Number(nextDifficulty.toFixed(2)),
    elapsed_days: elapsedDays,
    scheduled_days: nextScheduledDays,
    reps: current.reps + 1,
    lapses: nextLapses,
    due_at: nextDueAt.toISOString(),
    last_reviewed_at: reviewTime.toISOString(),
  };
}

export function previewIntervalLabel(current: SrsScheduleState, rating: SrsRating): string {
  const next = scheduleSrs(current, rating);
  if (next.scheduled_days === 0) return '10 phút';
  if (next.scheduled_days === 1) return '1 ngày';
  if (next.scheduled_days < 30) return `${next.scheduled_days} ngày`;
  return `${Math.round(next.scheduled_days / 30)} tháng`;
}
