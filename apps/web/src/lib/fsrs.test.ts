import { describe, expect, it } from 'vitest';
import { initialScheduleState, scheduleSrs } from './fsrs';

describe('Web FSRS Scheduler', () => {
  it('computes initial intervals matching mobile scheduler', () => {
    const now = new Date('2026-12-13T10:00:00Z');
    const init = initialScheduleState();

    const again = scheduleSrs(init, 1, now);
    const hard = scheduleSrs(init, 2, now);
    const good = scheduleSrs(init, 3, now);
    const easy = scheduleSrs(init, 4, now);

    expect(again.state).toBe('learning');
    expect(again.scheduled_days).toBe(0);
    expect(again.lapses).toBe(1);

    expect(hard.scheduled_days).toBe(1);
    expect(good.state).toBe('review');
    expect(good.scheduled_days).toBeGreaterThanOrEqual(2);
    expect(easy.scheduled_days).toBeGreaterThan(good.scheduled_days);
  });

  it('increases interval on subsequent good reviews and handles lapse', () => {
    const t1 = new Date('2026-12-13T10:00:00Z');
    const s1 = scheduleSrs(initialScheduleState(), 3, t1);

    const t2 = new Date(t1.getTime() + s1.scheduled_days * 86400000);
    const s2 = scheduleSrs(s1, 3, t2);

    expect(s2.scheduled_days).toBeGreaterThan(s1.scheduled_days);
    expect(s2.reps).toBe(2);

    const lapsed = scheduleSrs(s2, 1, new Date(t2.getTime() + 86400000));
    expect(lapsed.state).toBe('relearning');
    expect(lapsed.lapses).toBe(1);
  });
});
