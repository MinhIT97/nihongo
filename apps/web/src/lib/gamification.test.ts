import { describe, expect, it } from 'vitest';
import { getRankForXp, splitSentenceChunks } from './gamification';

describe('gamification helpers', () => {
  it('calculates rank tiers correctly from XP', () => {
    expect(getRankForXp(0).title).toBe('Tập sự');
    expect(getRankForXp(250).title).toBe('Hạ nhẫn');
    expect(getRankForXp(1600).title).toBe('Thượng nhẫn');
    expect(getRankForXp(3500).title).toBe('Sư phụ');
  });

  it('prefers explicit grammar phrase chunks and falls back cleanly', () => {
    expect(splitSentenceChunks('私はミンです。', ['私は', 'ミン', 'です。'])).toEqual([
      '私は',
      'ミン',
      'です。',
    ]);
    const fallback = splitSentenceChunks('駅はあそこです。');
    expect(fallback.length).toBeGreaterThanOrEqual(2);
    expect(fallback.join('')).toBe('駅はあそこです。');
  });
});
