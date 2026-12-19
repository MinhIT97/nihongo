import { describe, expect, it } from 'vitest';
import { buildConjugationDrill } from './conjugation';
import { getRankForXp, splitSentenceChunks } from './gamification';
import { computeLevelStats, mergeItemsById, type ContentBundle } from './store';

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

  it('builds conjugation drills with valid answer in options and merges level bundles', () => {
    const drill = buildConjugationDrill(6);
    expect(drill).toHaveLength(6);
    for (const q of drill) {
      expect(q.options).toContain(q.answer);
      expect(new Set(q.options).size).toBeGreaterThanOrEqual(3);
    }

    const merged = mergeItemsById(
      [{ id: 'a', v: 1 }],
      [{ id: 'a', v: 2 }, { id: 'b', v: 3 }]
    );
    expect(merged).toEqual([{ id: 'a', v: 2 }, { id: 'b', v: 3 }]);

    const stats = computeLevelStats({
      kanas: [],
      kanjis: [],
      vocabularies: [
        {
          id: 'v1',
          lesson_number: 1,
          topic: 'T1',
          word: '言葉',
          reading: 'ことば',
          romaji: 'kotoba',
          meaning_vi: 'Từ vựng',
          part_of_speech: 'Danh từ',
          jlpt_level: 'N4',
          kanji_refs: [],
        },
      ],
      grammars: [],
      dialogues: [],
    } satisfies ContentBundle);
    expect(stats.find((s) => s.level === 'N4')?.isReady).toBe(true);
    expect(stats.find((s) => s.level === 'N3')?.isReady).toBe(false);
  });
});
