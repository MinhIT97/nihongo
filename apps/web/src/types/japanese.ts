export interface KanaItem {
  id: string;
  char: string;
  romaji: string;
  type: 'hiragana' | 'katakana';
  category: 'seion' | 'dakuon' | 'handakuon';
  row_group: string;
  stroke_count: number;
  mnemonic?: string;
  example_word?: string;
  example_meaning?: string;
}

export interface KanjiExample {
  word: string;
  reading: string;
  meaning_vi: string;
}

export interface KanjiItem {
  id: string;
  character: string;
  han_viet: string;
  meaning_vi: string;
  on_yomi: string[];
  kun_yomi: string[];
  stroke_count: number;
  radical?: string;
  jlpt_level: string;
  mnemonic_vi?: string;
  examples: KanjiExample[];
}

export interface VocabItem {
  id: string;
  lesson_number: number;
  topic: string;
  word: string;
  reading: string;
  romaji: string;
  meaning_vi: string;
  part_of_speech: string;
  jlpt_level: string;
  kanji_refs: string[];
  example_ja?: string;
  example_furigana?: string;
  example_vi?: string;
}

export interface GrammarExample {
  ja: string;
  furigana: string;
  vi: string;
}

export interface GrammarItem {
  id: string;
  lesson_number: number;
  pattern: string;
  title_vi: string;
  formation: string;
  explanation_vi: string;
  jlpt_level: string;
  examples: GrammarExample[];
}

export type SrsItemType = 'vocab' | 'kanji' | 'kana' | 'grammar';
export type SrsCardStateName = 'new' | 'learning' | 'review' | 'relearning';

export interface SrsCardRecord {
  item_type: SrsItemType;
  item_id: string;
  state: SrsCardStateName;
  stability: number;
  difficulty: number;
  elapsed_days: number;
  scheduled_days: number;
  reps: number;
  lapses: number;
  due_at: string | null;
  last_reviewed_at: string | null;
  client_updated_at: string;
  is_dirty?: boolean;
}

export interface ReviewLogRecord {
  item_type: SrsItemType;
  item_id: string;
  rating: 1 | 2 | 3 | 4;
  state_before: SrsCardStateName;
  state_after: SrsCardStateName;
  stability_after: number;
  difficulty_after: number;
  scheduled_days: number;
  client_log_uuid: string;
  study_date: string;
  reviewed_at: string;
  is_synced?: boolean;
}

export interface DailyStatRecord {
  study_date: string;
  reviews_count: number;
  new_cards_count: number;
  correct_count: number;
  study_seconds: number;
  client_updated_at: string;
  is_dirty?: boolean;
}

export interface AuthUser {
  id: number;
  name: string;
  email: string;
  email_verified?: boolean;
  avatar_url?: string | null;
  daily_goal: number;
  preferred_level: string;
}
