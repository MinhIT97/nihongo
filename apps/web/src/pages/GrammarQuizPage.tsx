import React, { useEffect, useMemo, useRef, useState } from 'react';
import {
  ChevronDown,
  Clock,
  Flame,
  GraduationCap,
  Headphones,
  HelpCircle,
  MessageCircle,
  Play,
  Puzzle,
  RotateCcw,
  Sparkles,
  Square,
  Volume2,
  X,
} from 'lucide-react';
import { HankoStamp } from '../components/JapaneseArt';
import { useApp } from '../context/appContextDef';
import { buildConjugationDrill, CONJUGATION_ENTRIES } from '../lib/conjugation';
import { addBonusXp, playFeedbackTone, splitSentenceChunks } from '../lib/gamification';
import { speakJapanese } from '../lib/tts';
import type { DialogueItem, GrammarItem, KanjiItem, VocabItem } from '../types/japanese';

export type QuizMode = 'vocab' | 'listening' | 'builder' | 'kaiwa' | 'jlpt' | 'conjugation';

function shuffleArray<T>(items: T[]): T[] {
  const arr = [...items];
  for (let i = arr.length - 1; i > 0; i--) {
    const j = Math.floor(Math.random() * (i + 1));
    [arr[i], arr[j]] = [arr[j], arr[i]];
  }
  return arr;
}

export const GrammarQuizPage: React.FC<{
  initialQuizMode?: QuizMode | null;
  onOpenLevelPicker?: () => void;
  onClearQuizOpen?: () => void;
}> = ({ initialQuizMode = null, onOpenLevelPicker, onClearQuizOpen }) => {
  const { content, settings, activeLevel, setActiveLevel, refreshSummary } = useApp();
  const [selectedTopic, setSelectedTopic] = useState<string | null>(null);
  const [expandedId, setExpandedId] = useState<string | null>(null);
  const [activeQuiz, setActiveQuiz] = useState<QuizMode | null>(initialQuizMode);

  const levelGrammars = useMemo(
    () => content.grammars.filter((g) => g.jlpt_level === activeLevel),
    [content.grammars, activeLevel]
  );
  const levelVocabs = useMemo(
    () => content.vocabularies.filter((v) => v.jlpt_level === activeLevel),
    [content.vocabularies, activeLevel]
  );
  const levelKanjis = useMemo(
    () => content.kanjis.filter((k) => k.jlpt_level === activeLevel),
    [content.kanjis, activeLevel]
  );
  const levelDialogues = useMemo(
    () => content.dialogues.filter((d) => d.jlpt_level === activeLevel),
    [content.dialogues, activeLevel]
  );

  const topics = useMemo(
    () => Array.from(new Set(levelGrammars.map((g) => g.topic ?? `Bài ${g.lesson_number}`))),
    [levelGrammars]
  );

  const filteredGrammars = useMemo(() => {
    if (!selectedTopic) return levelGrammars;
    return levelGrammars.filter((g) => (g.topic ?? `Bài ${g.lesson_number}`) === selectedTopic);
  }, [levelGrammars, selectedTopic]);

  const closeQuiz = () => {
    setActiveQuiz(null);
    onClearQuizOpen?.();
  };

  return (
    <div className="space-y-5">
      <div className="flex flex-wrap items-center justify-between gap-3">
        <div>
          <div className="flex items-center gap-2.5">
            <h1 className="text-2xl font-black text-[#14213D]">Ngữ pháp & Luyện tập {activeLevel}</h1>
            {onOpenLevelPicker && (
              <button
                type="button"
                onClick={onOpenLevelPicker}
                className="cursor-pointer rounded-full bg-[#14213D]/10 px-3 py-1 text-xs font-extrabold text-[#14213D] hover:bg-[#14213D]/15"
              >
                Đổi cấp độ ▾
              </button>
            )}
          </div>
          <p className="text-sm text-[#647084]">
            Cấu trúc câu JLPT {activeLevel}, ghép câu ngữ pháp và luyện nghe phản xạ nhận XP.
          </p>
        </div>
        <div className="flex flex-wrap gap-2">
          <button
            disabled={levelDialogues.length === 0}
            onClick={() => setActiveQuiz('kaiwa')}
            className="inline-flex cursor-pointer items-center gap-2 rounded-2xl bg-[#14213D]/10 px-4 py-2.5 text-xs font-extrabold text-[#14213D] transition hover:bg-[#14213D]/15 disabled:opacity-40"
          >
            <MessageCircle className="h-4 w-4 text-[#D94E41]" /> Hội thoại Kaiwa ({levelDialogues.length})
          </button>
          <button
            disabled={levelVocabs.length === 0 || levelGrammars.length === 0}
            onClick={() => setActiveQuiz('jlpt')}
            className="inline-flex cursor-pointer items-center gap-2 rounded-2xl bg-[#E09F3E]/18 px-4 py-2.5 text-xs font-extrabold text-[#9A6310] transition hover:bg-[#E09F3E]/28 disabled:opacity-40"
          >
            <GraduationCap className="h-4 w-4" /> Thi thử JLPT {activeLevel}
          </button>
          <button
            disabled={levelGrammars.length === 0}
            onClick={() => setActiveQuiz('builder')}
            className="inline-flex cursor-pointer items-center gap-2 rounded-2xl bg-[#237A57] px-4 py-2.5 text-xs font-extrabold text-white shadow-md shadow-[#237A57]/20 transition hover:brightness-110 disabled:opacity-40"
          >
            <Puzzle className="h-4 w-4" /> Ghép câu Ngữ pháp
          </button>
          <button
            disabled={levelVocabs.length === 0}
            onClick={() => setActiveQuiz('listening')}
            className="inline-flex cursor-pointer items-center gap-2 rounded-2xl bg-[#14213D] px-4 py-2.5 text-xs font-extrabold text-white shadow-md shadow-[#14213D]/20 transition hover:brightness-110 disabled:opacity-40"
          >
            <Headphones className="h-4 w-4" /> Nghe & Chọn
          </button>
          <button
            disabled={levelVocabs.length === 0}
            onClick={() => setActiveQuiz('vocab')}
            className="inline-flex cursor-pointer items-center gap-2 rounded-2xl bg-[#D94E41] px-4 py-2.5 text-xs font-extrabold text-white shadow-md shadow-[#D94E41]/25 transition hover:brightness-110 disabled:opacity-40"
          >
            <HelpCircle className="h-4 w-4" /> Quiz Từ vựng
          </button>
          <button
            onClick={() => setActiveQuiz('conjugation')}
            className="inline-flex cursor-pointer items-center gap-2 rounded-2xl border border-[#EAE3D5] bg-white px-4 py-2.5 text-xs font-extrabold text-[#14213D] shadow-xs transition hover:border-[#14213D]/35"
          >
            <Sparkles className="h-4 w-4 text-[#E09F3E]" /> Chia thể Động từ
          </button>
        </div>
      </div>

      {levelGrammars.length === 0 ? (
        <div className="rounded-3xl border border-[#EAE3D5] bg-white p-10 text-center shadow-xs">
          <HankoStamp text={activeLevel} size={54} color="#237A57" />
          <h2 className="mt-4 text-lg font-black text-[#14213D]">
            Gói Ngữ pháp & Kaiwa {activeLevel} chưa có dữ liệu
          </h2>
          <p className="mt-1 text-sm text-[#647084]">
            Hiện tại dữ liệu hoàn chỉnh đang có ở JLPT N5. Các cấp độ cao hơn sẽ cập nhật dần theo lộ trình.
          </p>
          <button
            onClick={() => setActiveLevel('N5')}
            className="mt-4 cursor-pointer rounded-2xl bg-[#D94E41] px-5 py-2.5 text-xs font-extrabold text-white"
          >
            Quay về JLPT N5
          </button>
        </div>
      ) : (
        <>
          <div className="flex flex-wrap gap-2">
            <button
              onClick={() => setSelectedTopic(null)}
              className={`cursor-pointer rounded-xl border px-3.5 py-1.5 text-xs font-bold transition ${
                selectedTopic === null
                  ? 'border-[#14213D] bg-[#14213D] text-white'
                  : 'border-[#EAE3D5] bg-white text-[#647084]'
              }`}
            >
              Tất cả chủ đề ({levelGrammars.length})
            </button>
        {topics.map((t) => (
          <button
            key={t}
            onClick={() => setSelectedTopic(t)}
            className={`cursor-pointer rounded-xl border px-3.5 py-1.5 text-xs font-bold transition ${
              selectedTopic === t
                ? 'border-[#14213D] bg-[#14213D] text-white'
                : 'border-[#EAE3D5] bg-white text-[#647084]'
            }`}
          >
            {t}
          </button>
        ))}
      </div>

      <div className="space-y-3">
        {filteredGrammars.map((g, i) => {
          const open = expandedId === g.id;
          return (
            <div
              key={g.id}
              className="overflow-hidden rounded-3xl border border-[#EAE3D5] bg-white shadow-xs transition"
            >
              <button
                onClick={() => setExpandedId(open ? null : g.id)}
                className="flex w-full cursor-pointer items-center justify-between gap-4 p-5 text-left"
              >
                <div className="flex items-center gap-3.5">
                  <div className="flex h-10 w-10 shrink-0 items-center justify-center rounded-xl bg-[#14213D]/10 text-sm font-black text-[#14213D]">
                    {String(i + 1).padStart(2, '0')}
                  </div>
                  <div>
                    <div className="font-jp text-base font-black text-[#14213D] md:text-lg">
                      {g.pattern}
                    </div>
                    <div className="text-xs font-medium text-[#647084]">
                      {g.topic ?? `Bài ${g.lesson_number}`} • {g.title_vi}
                    </div>
                  </div>
                </div>
                <ChevronDown
                  className={`h-5 w-5 shrink-0 text-[#647084] transition-transform ${
                    open ? 'rotate-180' : ''
                  }`}
                />
              </button>

              {open && (
                <div className="space-y-3 border-t border-[#EAE3D5] bg-[#FAF8F3] p-5">
                  <div className="rounded-2xl bg-[#D94E41]/10 px-4 py-2.5 text-sm font-bold text-[#D94E41]">
                    Cấu trúc: {g.formation}
                  </div>
                  <p className="text-sm leading-relaxed text-[#14213D]">{g.explanation_vi}</p>
                  <div className="space-y-2 pt-1">
                    {g.examples.map((ex, idx) => (
                      <div
                        key={idx}
                        className="flex items-center justify-between gap-3 rounded-2xl border border-[#EAE3D5] bg-white px-4 py-3"
                      >
                        <div>
                          <div className="font-jp text-sm font-bold text-[#14213D]">{ex.ja}</div>
                          {settings.showFurigana && (
                            <div className="font-jp text-xs text-[#647084]">{ex.furigana}</div>
                          )}
                          <div className="mt-0.5 text-xs font-semibold text-[#647084]">{ex.vi}</div>
                        </div>
                        <button
                          onClick={() => speakJapanese(ex.ja)}
                          className="cursor-pointer rounded-xl bg-[#14213D]/8 p-2 text-[#14213D] hover:bg-[#14213D]/15"
                        >
                          <Volume2 className="h-4 w-4" />
                        </button>
                      </div>
                    ))}
                  </div>
                </div>
              )}
            </div>
          );
        })}
      </div>
        </>
      )}

      {(activeQuiz === 'vocab' || activeQuiz === 'listening') && (
        <VocabOrListeningQuizModal
          vocabularies={levelVocabs}
          levelLabel={activeLevel}
          listeningOnly={activeQuiz === 'listening'}
          onEarnedXp={() => refreshSummary()}
          onClose={closeQuiz}
        />
      )}

      {activeQuiz === 'builder' && (
        <SentenceBuilderModal
          grammars={filteredGrammars.length > 0 ? filteredGrammars : levelGrammars}
          topicLabel={selectedTopic ?? `Tất cả ngữ pháp ${activeLevel}`}
          onEarnedXp={() => refreshSummary()}
          onClose={closeQuiz}
        />
      )}

      {activeQuiz === 'kaiwa' && (
        <KaiwaModal
          dialogues={levelDialogues}
          levelLabel={activeLevel}
          showFurigana={settings.showFurigana}
          onEarnedXp={() => refreshSummary()}
          onClose={closeQuiz}
        />
      )}

      {activeQuiz === 'jlpt' && (
        <JlptMockTestModal
          vocabularies={levelVocabs}
          kanjis={levelKanjis}
          grammars={levelGrammars}
          levelLabel={activeLevel}
          onEarnedXp={() => refreshSummary()}
          onClose={closeQuiz}
        />
      )}

      {activeQuiz === 'conjugation' && (
        <ConjugationModal
          onEarnedXp={() => refreshSummary()}
          onClose={closeQuiz}
        />
      )}
    </div>
  );
};

interface QuizQuestionState {
  item: VocabItem;
  options: string[];
}

function buildVocabQuestions(vocabularies: VocabItem[]): QuizQuestionState[] {
  const picked = shuffleArray(vocabularies).slice(0, Math.min(10, vocabularies.length));
  return picked.map((item) => {
    const distractors = shuffleArray(
      Array.from(new Set(vocabularies.filter((v) => v.id !== item.id).map((v) => v.meaning_vi)))
    ).slice(0, 3);
    return {
      item,
      options: shuffleArray([item.meaning_vi, ...distractors]),
    };
  });
}

const VocabOrListeningQuizModal: React.FC<{
  vocabularies: VocabItem[];
  levelLabel: string;
  listeningOnly: boolean;
  onEarnedXp: () => void;
  onClose: () => void;
}> = ({ vocabularies, levelLabel, listeningOnly, onEarnedXp, onClose }) => {
  const [questions, setQuestions] = useState<QuizQuestionState[]>(() =>
    buildVocabQuestions(vocabularies)
  );
  const [idx, setIdx] = useState(0);
  const [score, setScore] = useState(0);
  const [combo, setCombo] = useState(0);
  const [bestCombo, setBestCombo] = useState(0);
  const [earnedXp, setEarnedXp] = useState(0);
  const [picked, setPicked] = useState<string | null>(null);

  const current = questions[idx];

  useEffect(() => {
    if (listeningOnly && current && !picked) {
      speakJapanese(current.item.reading, 0.72);
    }
  }, [listeningOnly, current, picked]);

  const handlePick = (opt: string) => {
    if (!current || picked) return;
    setPicked(opt);
    const isCorrect = opt === current.item.meaning_vi;
    if (isCorrect) {
      const nextCombo = combo + 1;
      const gain = 10 + Math.min(10, nextCombo * 2);
      setScore((s) => s + 1);
      setCombo(nextCombo);
      setBestCombo((b) => Math.max(b, nextCombo));
      setEarnedXp((x) => x + gain);
      addBonusXp(gain);
      onEarnedXp();
      playFeedbackTone(idx + 1 >= questions.length ? 'finish' : nextCombo >= 3 ? 'combo' : 'correct');
    } else {
      setCombo(0);
      playFeedbackTone(idx + 1 >= questions.length ? 'finish' : 'wrong');
    }
    speakJapanese(current.item.reading, 0.8);
  };

  const resetRun = () => {
    setQuestions(buildVocabQuestions(vocabularies));
    setIdx(0);
    setScore(0);
    setCombo(0);
    setBestCombo(0);
    setEarnedXp(0);
    setPicked(null);
  };

  return (
    <div className="fixed inset-0 z-50 flex items-center justify-center bg-[#14213D]/55 p-4 backdrop-blur-xs">
      <div className="w-full max-w-md rounded-[28px] border border-[#EAE3D5] bg-[#F6F3EC] p-6 shadow-2xl">
        <div className="mb-4 flex items-center justify-between">
          <div className="flex items-center gap-2">
            <h3 className="text-lg font-black text-[#14213D]">
              {listeningOnly ? `Nghe & Chọn Từ vựng ${levelLabel}` : `Trắc nghiệm Từ vựng ${levelLabel}`}
            </h3>
            {combo >= 2 && idx < questions.length && (
              <span className="inline-flex items-center gap-1 rounded-full bg-[#D94E41]/15 px-2.5 py-0.5 text-[11px] font-extrabold text-[#D94E41]">
                <Flame className="h-3 w-3" /> x{combo}
              </span>
            )}
          </div>
          <button onClick={onClose} className="cursor-pointer rounded-xl bg-white p-2 text-[#647084]">
            <X className="h-4 w-4" />
          </button>
        </div>

        {idx >= questions.length ? (
          <div className="rounded-3xl border border-[#EAE3D5] bg-white p-8 text-center">
            <div className="mb-3 flex justify-center">
              <HankoStamp text="満点" size={56} color="#237A57" />
            </div>
            <div className="text-xl font-black text-[#14213D]">
              Kết quả: {score} / {questions.length}
            </div>
            <div className="mt-3 flex flex-wrap justify-center gap-2">
              <span className="inline-flex items-center gap-1 rounded-full bg-[#E09F3E]/15 px-3 py-1 text-xs font-extrabold text-[#B87A1E]">
                <Sparkles className="h-3.5 w-3.5" /> +{earnedXp} XP
              </span>
              {bestCombo >= 2 && (
                <span className="inline-flex items-center gap-1 rounded-full bg-[#D94E41]/12 px-3 py-1 text-xs font-extrabold text-[#D94E41]">
                  <Flame className="h-3.5 w-3.5" /> Combo tối đa x{bestCombo}
                </span>
              )}
            </div>
            <button
              onClick={resetRun}
              className="mt-5 inline-flex cursor-pointer items-center gap-2 rounded-2xl bg-[#D94E41] px-5 py-3 text-sm font-extrabold text-white"
            >
              <RotateCcw className="h-4 w-4" /> Thi lượt mới
            </button>
          </div>
        ) : (
          <div className="space-y-4">
            <div className="flex justify-between text-xs font-bold text-[#647084]">
              <span>
                Câu {idx + 1} / {questions.length}
              </span>
              <span>
                Điểm: {score} • +{earnedXp} XP
              </span>
            </div>

            <div className="rounded-3xl border border-[#EAE3D5] bg-white p-6 text-center shadow-xs">
              {listeningOnly && !picked ? (
                <div className="space-y-3 py-2">
                  <div className="mx-auto flex h-16 w-16 items-center justify-center rounded-full bg-[#14213D]/10 text-[#14213D]">
                    <Headphones className="h-8 w-8" />
                  </div>
                  <p className="text-xs font-bold text-[#647084]">
                    Bấm nghe và chọn nghĩa đúng bên dưới
                  </p>
                  <div className="flex justify-center gap-2">
                    <button
                      onClick={() => speakJapanese(current.item.reading, 0.72)}
                      className="inline-flex cursor-pointer items-center gap-1.5 rounded-full bg-[#14213D] px-4 py-2 text-xs font-bold text-white"
                    >
                      <Volume2 className="h-3.5 w-3.5" /> Nghe chuẩn
                    </button>
                    <button
                      onClick={() => speakJapanese(current.item.reading, 0.5)}
                      className="inline-flex cursor-pointer items-center gap-1.5 rounded-full bg-[#14213D]/8 px-3.5 py-2 text-xs font-bold text-[#14213D]"
                    >
                      Nghe chậm
                    </button>
                  </div>
                </div>
              ) : (
                <>
                  <div className="font-jp text-4xl font-black text-[#14213D]">
                    {current.item.word}
                  </div>
                  <div className="mt-1 font-jp text-sm text-[#647084]">
                    {current.item.reading}
                  </div>
                  <button
                    onClick={() => speakJapanese(current.item.reading)}
                    className="mt-3 inline-flex cursor-pointer items-center gap-1.5 rounded-full bg-[#14213D]/8 px-3 py-1.5 text-xs font-bold text-[#14213D]"
                  >
                    <Volume2 className="h-3.5 w-3.5" /> Nghe
                  </button>
                </>
              )}
            </div>

            <div className="space-y-2">
              {current.options.map((opt) => {
                const isCorrect = opt === current.item.meaning_vi;
                const isSelected = picked === opt;
                let cls = 'border-[#EAE3D5] bg-white text-[#14213D] hover:border-[#14213D]/40';
                if (picked) {
                  if (isCorrect) cls = 'border-[#237A57] bg-[#237A57]/15 text-[#237A57]';
                  else if (isSelected) cls = 'border-[#D94E41] bg-[#D94E41]/15 text-[#D94E41]';
                }
                return (
                  <button
                    key={opt}
                    onClick={() => handlePick(opt)}
                    className={`w-full cursor-pointer rounded-2xl border-2 px-4 py-3 text-sm font-bold transition ${cls}`}
                  >
                    {opt}
                  </button>
                );
              })}
            </div>

            {picked && (
              <button
                onClick={() => {
                  setIdx((i) => i + 1);
                  setPicked(null);
                }}
                className="w-full cursor-pointer rounded-2xl bg-[#14213D] py-3 text-sm font-extrabold text-white"
              >
                {idx + 1 === questions.length ? 'Hoàn tất' : 'Câu tiếp theo'}
              </button>
            )}
          </div>
        )}
      </div>
    </div>
  );
};

interface BuilderQuestion {
  grammar: GrammarItem;
  ja: string;
  furigana: string;
  vi: string;
  targetChunks: string[];
  pool: Array<{ id: number; text: string }>;
}

function buildSentenceQuestions(grammars: GrammarItem[]): BuilderQuestion[] {
  const all = grammars.flatMap((grammar) =>
    grammar.examples.map((ex) => {
      const targetChunks = splitSentenceChunks(ex.ja, ex.chunks);
      const indexed = targetChunks.map((text, i) => ({ id: i, text }));
      return {
        grammar,
        ja: ex.ja,
        furigana: ex.furigana,
        vi: ex.vi,
        targetChunks,
        pool: shuffleArray(indexed),
      };
    })
  );
  return shuffleArray(all).slice(0, Math.min(8, all.length));
}

const SentenceBuilderModal: React.FC<{
  grammars: GrammarItem[];
  topicLabel: string;
  onEarnedXp: () => void;
  onClose: () => void;
}> = ({ grammars, topicLabel, onEarnedXp, onClose }) => {
  const [questions, setQuestions] = useState<BuilderQuestion[]>(() =>
    buildSentenceQuestions(grammars)
  );
  const [idx, setIdx] = useState(0);
  const [selectedIds, setSelectedIds] = useState<number[]>([]);
  const [checked, setChecked] = useState<'idle' | 'correct' | 'wrong'>('idle');
  const [score, setScore] = useState(0);
  const [combo, setCombo] = useState(0);
  const [earnedXp, setEarnedXp] = useState(0);
  const [showHint, setShowHint] = useState(false);

  const current = questions[idx];

  const selectedChunks = useMemo(() => {
    if (!current) return [];
    return selectedIds
      .map((id) => current.pool.find((p) => p.id === id))
      .filter((x): x is { id: number; text: string } => Boolean(x));
  }, [current, selectedIds]);

  const checkAnswer = () => {
    if (!current || checked !== 'idle') return;
    const built = selectedChunks.map((c) => c.text).join('');
    const isCorrect = built === current.ja;
    setChecked(isCorrect ? 'correct' : 'wrong');
    if (isCorrect) {
      const nextCombo = combo + 1;
      const gain = 15 + Math.min(10, nextCombo * 2);
      setScore((s) => s + 1);
      setCombo(nextCombo);
      setEarnedXp((x) => x + gain);
      addBonusXp(gain);
      onEarnedXp();
      playFeedbackTone(idx + 1 >= questions.length ? 'finish' : nextCombo >= 3 ? 'combo' : 'correct');
    } else {
      setCombo(0);
      playFeedbackTone(idx + 1 >= questions.length ? 'finish' : 'wrong');
    }
    speakJapanese(current.ja, 0.78);
  };

  const resetRun = () => {
    setQuestions(buildSentenceQuestions(grammars));
    setIdx(0);
    setSelectedIds([]);
    setChecked('idle');
    setScore(0);
    setCombo(0);
    setEarnedXp(0);
    setShowHint(false);
  };

  return (
    <div className="fixed inset-0 z-50 flex items-center justify-center bg-[#14213D]/55 p-4 backdrop-blur-xs">
      <div className="w-full max-w-lg rounded-[28px] border border-[#EAE3D5] bg-[#F6F3EC] p-6 shadow-2xl">
        <div className="mb-4 flex items-center justify-between gap-2">
          <div>
            <h3 className="text-lg font-black text-[#14213D]">Ghép câu Ngữ pháp</h3>
            <p className="text-[11px] font-bold text-[#647084]">{topicLabel}</p>
          </div>
          <div className="flex items-center gap-2">
            {combo >= 2 && idx < questions.length && (
              <span className="inline-flex items-center gap-1 rounded-full bg-[#D94E41]/15 px-2.5 py-0.5 text-[11px] font-extrabold text-[#D94E41]">
                <Flame className="h-3 w-3" /> x{combo}
              </span>
            )}
            <button onClick={onClose} className="cursor-pointer rounded-xl bg-white p-2 text-[#647084]">
              <X className="h-4 w-4" />
            </button>
          </div>
        </div>

        {idx >= questions.length ? (
          <div className="rounded-3xl border border-[#EAE3D5] bg-white p-8 text-center">
            <div className="mb-3 flex justify-center">
              <HankoStamp text="達成" size={56} color="#237A57" />
            </div>
            <div className="text-xl font-black text-[#14213D]">
              Hoàn thành: {score} / {questions.length} câu đúng
            </div>
            <div className="mt-3 inline-flex items-center gap-1 rounded-full bg-[#E09F3E]/15 px-3 py-1 text-xs font-extrabold text-[#B87A1E]">
              <Sparkles className="h-3.5 w-3.5" /> +{earnedXp} XP tích lũy
            </div>
            <div>
              <button
                onClick={resetRun}
                className="mt-5 inline-flex cursor-pointer items-center gap-2 rounded-2xl bg-[#237A57] px-5 py-3 text-sm font-extrabold text-white"
              >
                <RotateCcw className="h-4 w-4" /> Luyện bộ câu mới
              </button>
            </div>
          </div>
        ) : (
          <div className="space-y-4">
            <div className="flex justify-between text-xs font-bold text-[#647084]">
              <span>
                Câu {idx + 1} / {questions.length}
              </span>
              <span>
                Đúng: {score} • +{earnedXp} XP
              </span>
            </div>

            <div className="rounded-3xl border border-[#EAE3D5] bg-white p-5 shadow-xs">
              <div className="text-[11px] font-extrabold text-[#237A57] uppercase">
                Dịch sang tiếng Nhật
              </div>
              <div className="mt-1 text-lg font-black text-[#14213D]">{current.vi}</div>
              <div className="mt-2 flex flex-wrap items-center gap-2">
                <button
                  onClick={() => setShowHint((h) => !h)}
                  className="cursor-pointer rounded-full bg-[#14213D]/8 px-3 py-1 text-[11px] font-bold text-[#14213D]"
                >
                  {showHint ? current.grammar.pattern : 'Xem gợi ý mẫu câu'}
                </button>
                <button
                  onClick={() => speakJapanese(current.ja, 0.72)}
                  className="inline-flex cursor-pointer items-center gap-1 rounded-full bg-[#D94E41]/10 px-3 py-1 text-[11px] font-bold text-[#D94E41]"
                >
                  <Volume2 className="h-3 w-3" /> Nghe mẫu
                </button>
              </div>
            </div>

            {/* Answer Zone */}
            <div
              className={`min-h-18 rounded-2xl border-2 border-dashed p-3.5 transition ${
                checked === 'correct'
                  ? 'border-[#237A57] bg-[#237A57]/10'
                  : checked === 'wrong'
                    ? 'border-[#D94E41] bg-[#D94E41]/10'
                    : 'border-[#D8D0C0] bg-white'
              }`}
            >
              {selectedChunks.length === 0 ? (
                <div className="flex h-10 items-center justify-center text-xs font-semibold text-[#647084]">
                  Chạm các mảnh từ bên dưới để ghép câu...
                </div>
              ) : (
                <div className="flex flex-wrap gap-2">
                  {selectedChunks.map((chunk) => (
                    <button
                      key={chunk.id}
                      onClick={() => {
                        if (checked !== 'idle') return;
                        setSelectedIds((prev) => prev.filter((id) => id !== chunk.id));
                      }}
                      className="cursor-pointer rounded-xl border border-[#14213D]/20 bg-[#F6F3EC] px-3 py-1.5 font-jp text-sm font-black text-[#14213D] shadow-2xs"
                    >
                      {chunk.text}
                    </button>
                  ))}
                </div>
              )}
            </div>

            {checked !== 'idle' && (
              <div
                className={`rounded-2xl px-4 py-3 text-xs font-bold ${
                  checked === 'correct'
                    ? 'bg-[#237A57]/12 text-[#237A57]'
                    : 'bg-[#D94E41]/12 text-[#D94E41]'
                }`}
              >
                {checked === 'correct' ? 'Chính xác!' : `Đáp án đúng: ${current.ja}`}
                <div className="mt-0.5 font-jp font-semibold text-[#647084]">
                  {current.furigana}
                </div>
              </div>
            )}

            {/* Word Bank */}
            {checked === 'idle' && (
              <div className="flex flex-wrap justify-center gap-2 pt-1">
                {current.pool.map((chunk) => {
                  const used = selectedIds.includes(chunk.id);
                  return (
                    <button
                      key={chunk.id}
                      disabled={used}
                      onClick={() => setSelectedIds((prev) => [...prev, chunk.id])}
                      className={`cursor-pointer rounded-xl border px-3.5 py-2 font-jp text-sm font-bold transition ${
                        used
                          ? 'border-[#EAE3D5] bg-[#EAE3D5]/45 text-transparent'
                          : 'border-[#EAE3D5] bg-white text-[#14213D] shadow-xs hover:border-[#14213D]/40'
                      }`}
                    >
                      {chunk.text}
                    </button>
                  );
                })}
              </div>
            )}

            <div className="flex gap-2 pt-1">
              {checked === 'idle' ? (
                <>
                  <button
                    onClick={() => setSelectedIds([])}
                    disabled={selectedIds.length === 0}
                    className="cursor-pointer rounded-2xl border border-[#EAE3D5] bg-white px-4 py-3 text-xs font-bold text-[#647084] disabled:opacity-45"
                  >
                    Xóa hết
                  </button>
                  <button
                    onClick={checkAnswer}
                    disabled={selectedIds.length === 0}
                    className="flex-1 cursor-pointer rounded-2xl bg-[#237A57] py-3 text-sm font-extrabold text-white disabled:opacity-45"
                  >
                    Kiểm tra đáp án
                  </button>
                </>
              ) : (
                <button
                  onClick={() => {
                    setIdx((i) => i + 1);
                    setSelectedIds([]);
                    setChecked('idle');
                    setShowHint(false);
                  }}
                  className="w-full cursor-pointer rounded-2xl bg-[#14213D] py-3 text-sm font-extrabold text-white"
                >
                  {idx + 1 === questions.length ? 'Xem tổng kết' : 'Câu tiếp theo'}
                </button>
              )}
            </div>
          </div>
        )}
      </div>
    </div>
  );
};

const KaiwaModal: React.FC<{
  dialogues: DialogueItem[];
  levelLabel: string;
  showFurigana: boolean;
  onEarnedXp: () => void;
  onClose: () => void;
}> = ({ dialogues, levelLabel, showFurigana, onEarnedXp, onClose }) => {
  const [selectedIdx, setSelectedIdx] = useState(0);
  const [showVi, setShowVi] = useState(true);
  const [localFurigana, setLocalFurigana] = useState(showFurigana);
  const [activeLineIdx, setActiveLineIdx] = useState<number | null>(null);
  const [completedIds, setCompletedIds] = useState<string[]>([]);
  const [speechRate, setSpeechRate] = useState<number>(0.78);
  const playingRef = useRef(false);
  const timerRef = useRef<number | null>(null);

  const current = dialogues[selectedIdx];

  const stopPlayback = () => {
    playingRef.current = false;
    if (timerRef.current !== null) {
      window.clearTimeout(timerRef.current);
      timerRef.current = null;
    }
    if (typeof window !== 'undefined' && 'speechSynthesis' in window) {
      window.speechSynthesis.cancel();
    }
    setActiveLineIdx(null);
  };

  useEffect(() => stopPlayback, []);

  const playSequence = (startLine = 0) => {
    if (!current || startLine >= current.lines.length) {
      stopPlayback();
      return;
    }
    playingRef.current = true;
    setActiveLineIdx(startLine);
    const line = current.lines[startLine];
    speakJapanese(line.ja, speechRate);
    const baseMs = Math.max(2000, Math.min(4800, line.ja.length * 140));
    const waitMs = speechRate < 0.7 ? Math.round(baseMs * 1.35) : baseMs;
    timerRef.current = window.setTimeout(() => {
      if (playingRef.current) {
        playSequence(startLine + 1);
      }
    }, waitMs);
  };

  return (
    <div className="fixed inset-0 z-50 flex items-center justify-center bg-[#14213D]/55 p-4 backdrop-blur-xs">
      <div className="flex max-h-[90vh] w-full max-w-2xl flex-col overflow-hidden rounded-[28px] border border-[#EAE3D5] bg-[#F6F3EC] p-5 shadow-2xl md:p-6">
        <div className="mb-3 flex items-center justify-between gap-2">
          <div>
            <h3 className="text-lg font-black text-[#14213D]">Hội thoại Kaiwa {levelLabel}</h3>
            <p className="text-xs font-medium text-[#647084]">
              Luyện nghe & nói theo ngữ cảnh giao tiếp thực tế JLPT {levelLabel}
            </p>
          </div>
          <button
            onClick={() => {
              stopPlayback();
              onClose();
            }}
            className="cursor-pointer rounded-xl bg-white p-2 text-[#647084]"
          >
            <X className="h-4 w-4" />
          </button>
        </div>

        {/* Topic Strip */}
        <div className="mb-3 flex gap-2 overflow-x-auto pb-1">
          {dialogues.map((d, i) => (
            <button
              key={d.id}
              onClick={() => {
                stopPlayback();
                setSelectedIdx(i);
              }}
              className={`shrink-0 cursor-pointer rounded-xl border px-3 py-1.5 text-xs font-bold transition ${
                selectedIdx === i
                  ? 'border-[#14213D] bg-[#14213D] text-white'
                  : 'border-[#EAE3D5] bg-white text-[#647084]'
              }`}
            >
              Bài {d.lesson_number}: {d.topic}
            </button>
          ))}
        </div>

        {current && (
          <div className="flex-1 space-y-3 overflow-y-auto pr-1">
            <div className="rounded-2xl border border-[#EAE3D5] bg-white p-4">
              <div className="flex flex-wrap items-center justify-between gap-2">
                <div>
                  <div className="text-sm font-black text-[#14213D]">{current.title_vi}</div>
                  <div className="text-xs text-[#647084]">{current.context_vi}</div>
                </div>
                <span className="rounded-full bg-[#D94E41]/12 px-2.5 py-1 text-[11px] font-extrabold text-[#D94E41]">
                  {current.key_pattern}
                </span>
              </div>

              <div className="mt-3 flex flex-wrap items-center gap-2">
                {activeLineIdx === null ? (
                  <button
                    onClick={() => playSequence(0)}
                    className="inline-flex cursor-pointer items-center gap-1.5 rounded-xl bg-[#D94E41] px-3.5 py-2 text-xs font-extrabold text-white"
                  >
                    <Play className="h-3.5 w-3.5 fill-current" /> Phát cả hội thoại
                  </button>
                ) : (
                  <button
                    onClick={stopPlayback}
                    className="inline-flex cursor-pointer items-center gap-1.5 rounded-xl bg-[#14213D] px-3.5 py-2 text-xs font-extrabold text-white"
                  >
                    <Square className="h-3.5 w-3.5 fill-current" /> Dừng phát
                  </button>
                )}
                <button
                  onClick={() => setLocalFurigana((f) => !f)}
                  className="cursor-pointer rounded-xl border border-[#EAE3D5] bg-[#FAF8F3] px-3 py-2 text-xs font-bold text-[#14213D]"
                >
                  {localFurigana ? 'Ẩn Furigana' : 'Hiện Furigana'}
                </button>
                <button
                  onClick={() => setShowVi((v) => !v)}
                  className="cursor-pointer rounded-xl border border-[#EAE3D5] bg-[#FAF8F3] px-3 py-2 text-xs font-bold text-[#14213D]"
                >
                  {showVi ? 'Ẩn nghĩa Việt' : 'Hiện nghĩa Việt'}
                </button>
                <button
                  onClick={() => setSpeechRate((r) => (r < 0.7 ? 0.78 : 0.56))}
                  className="cursor-pointer rounded-xl border border-[#EAE3D5] bg-[#FAF8F3] px-3 py-2 text-xs font-bold text-[#D94E41]"
                >
                  Tốc độ: {speechRate < 0.7 ? '0.75x Chậm' : '1.0x Chuẩn'}
                </button>
              </div>
            </div>

            <div className="space-y-2.5">
              {current.lines.map((line, i) => {
                const isActive = activeLineIdx === i;
                return (
                  <div
                    key={i}
                    onClick={() => {
                      stopPlayback();
                      setActiveLineIdx(i);
                      speakJapanese(line.ja, speechRate);
                    }}
                    className={`flex cursor-pointer items-center justify-between gap-3 rounded-2xl border p-3.5 transition ${
                      isActive
                        ? 'border-[#D94E41] bg-[#FFF8F5] shadow-xs'
                        : 'border-[#EAE3D5] bg-white hover:border-[#14213D]/30'
                    }`}
                  >
                    <div>
                      <span className="text-[11px] font-extrabold text-[#D94E41] uppercase">
                        {line.speaker}
                      </span>
                      <div className="mt-0.5 font-jp text-base font-black text-[#14213D]">
                        {line.ja}
                      </div>
                      {localFurigana && (
                        <div className="font-jp text-xs text-[#647084]">{line.furigana}</div>
                      )}
                      {showVi && (
                        <div className="mt-1 text-xs font-semibold text-[#237A57]">{line.vi}</div>
                      )}
                    </div>
                    <Volume2 className="h-4 w-4 shrink-0 text-[#14213D]" />
                  </div>
                );
              })}
            </div>
          </div>
        )}

        {current && (
          <div className="mt-4 flex items-center justify-between gap-3 border-t border-[#EAE3D5] pt-3">
            <span className="text-xs font-bold text-[#647084]">
              Đã hoàn thành {completedIds.length}/{dialogues.length} bài hội thoại
            </span>
            <button
              disabled={completedIds.includes(current.id)}
              onClick={() => {
                if (completedIds.includes(current.id)) return;
                setCompletedIds((prev) => [...prev, current.id]);
                addBonusXp(20);
                onEarnedXp();
                playFeedbackTone('finish');
              }}
              className="cursor-pointer rounded-2xl bg-[#237A57] px-4 py-2.5 text-xs font-extrabold text-white disabled:opacity-50"
            >
              {completedIds.includes(current.id) ? 'Đã nhận +20 XP ✓' : 'Hoàn thành (+20 XP)'}
            </button>
          </div>
        )}
      </div>
    </div>
  );
};

interface MockQuestion {
  section: 'Từ vựng' | 'Kanji' | 'Ngữ pháp' | 'Nghe hiểu';
  prompt: string;
  subPrompt?: string;
  audioText?: string;
  options: string[];
  answer: string;
}

function buildJlptMockQuestions(
  vocabularies: VocabItem[],
  kanjis: KanjiItem[],
  grammars: GrammarItem[]
): MockQuestion[] {
  const qs: MockQuestion[] = [];

  for (const v of shuffleArray(vocabularies).slice(0, 3)) {
    const distractors = shuffleArray(
      Array.from(new Set(vocabularies.filter((x) => x.id !== v.id).map((x) => x.meaning_vi)))
    ).slice(0, 3);
    qs.push({
      section: 'Từ vựng',
      prompt: v.word,
      subPrompt: v.reading,
      audioText: v.reading,
      options: shuffleArray([v.meaning_vi, ...distractors]),
      answer: v.meaning_vi,
    });
  }

  for (const k of shuffleArray(kanjis).slice(0, 3)) {
    const distractors = shuffleArray(
      Array.from(
        new Set(kanjis.filter((x) => x.id !== k.id).map((x) => `${x.han_viet} — ${x.meaning_vi}`))
      )
    ).slice(0, 3);
    const ans = `${k.han_viet} — ${k.meaning_vi}`;
    qs.push({
      section: 'Kanji',
      prompt: k.character,
      subPrompt: `${k.stroke_count} nét • ${k.topic ?? 'N5'}`,
      options: shuffleArray([ans, ...distractors]),
      answer: ans,
    });
  }

  for (const g of shuffleArray(grammars).slice(0, 3)) {
    const distractors = shuffleArray(
      Array.from(new Set(grammars.filter((x) => x.id !== g.id).map((x) => x.title_vi)))
    ).slice(0, 3);
    qs.push({
      section: 'Ngữ pháp',
      prompt: g.pattern,
      subPrompt: g.examples[0]?.ja,
      audioText: g.examples[0]?.ja,
      options: shuffleArray([g.title_vi, ...distractors]),
      answer: g.title_vi,
    });
  }

  for (const v of shuffleArray(vocabularies).slice(0, 3)) {
    const distractors = shuffleArray(
      Array.from(new Set(vocabularies.filter((x) => x.id !== v.id).map((x) => x.meaning_vi)))
    ).slice(0, 3);
    qs.push({
      section: 'Nghe hiểu',
      prompt: 'Nghe âm thanh và chọn nghĩa đúng',
      audioText: v.reading,
      options: shuffleArray([v.meaning_vi, ...distractors]),
      answer: v.meaning_vi,
    });
  }

  return qs;
}

const JlptMockTestModal: React.FC<{
  vocabularies: VocabItem[];
  kanjis: KanjiItem[];
  grammars: GrammarItem[];
  levelLabel: string;
  onEarnedXp: () => void;
  onClose: () => void;
}> = ({ vocabularies, kanjis, grammars, levelLabel, onEarnedXp, onClose }) => {
  const [questions, setQuestions] = useState<MockQuestion[]>(() =>
    buildJlptMockQuestions(vocabularies, kanjis, grammars)
  );
  const [idx, setIdx] = useState(0);
  const [answers, setAnswers] = useState<Record<number, string>>({});
  const [secondsLeft, setSecondsLeft] = useState(300);
  const [finished, setFinished] = useState(false);

  useEffect(() => {
    if (finished) return;
    const id = window.setInterval(() => {
      setSecondsLeft((s) => {
        if (s <= 1) {
          setFinished(true);
          return 0;
        }
        return s - 1;
      });
    }, 1000);
    return () => window.clearInterval(id);
  }, [finished]);

  const current = questions[idx];

  const finishExam = (finalAnswers: Record<number, string>) => {
    setFinished(true);
    let correct = 0;
    questions.forEach((q, i) => {
      if (finalAnswers[i] === q.answer) correct++;
    });
    const xp = 20 + correct * 5;
    addBonusXp(xp);
    onEarnedXp();
    playFeedbackTone('finish');
  };

  const resetExam = () => {
    setQuestions(buildJlptMockQuestions(vocabularies, kanjis, grammars));
    setIdx(0);
    setAnswers({});
    setSecondsLeft(300);
    setFinished(false);
  };

  const mins = String(Math.floor(secondsLeft / 60)).padStart(2, '0');
  const secs = String(secondsLeft % 60).padStart(2, '0');

  const sectionBreakdown = useMemo(() => {
    const map: Record<string, { correct: number; total: number }> = {
      'Từ vựng': { correct: 0, total: 0 },
      Kanji: { correct: 0, total: 0 },
      'Ngữ pháp': { correct: 0, total: 0 },
      'Nghe hiểu': { correct: 0, total: 0 },
    };
    questions.forEach((q, i) => {
      map[q.section].total += 1;
      if (answers[i] === q.answer) map[q.section].correct += 1;
    });
    return map;
  }, [questions, answers]);

  const totalScore = Object.values(sectionBreakdown).reduce((sum, s) => sum + s.correct, 0);

  return (
    <div className="fixed inset-0 z-50 flex items-center justify-center bg-[#14213D]/55 p-4 backdrop-blur-xs">
      <div className="w-full max-w-lg rounded-[28px] border border-[#EAE3D5] bg-[#F6F3EC] p-6 shadow-2xl">
        <div className="mb-4 flex items-center justify-between gap-2">
          <div>
            <h3 className="text-lg font-black text-[#14213D]">Thi thử Mini JLPT {levelLabel}</h3>
            <p className="text-[11px] font-bold text-[#647084]">
              Từ vựng • Kanji • Ngữ pháp • Nghe hiểu
            </p>
          </div>
          <div className="flex items-center gap-2">
            {!finished && (
              <span className="inline-flex items-center gap-1 rounded-full bg-[#14213D] px-3 py-1 text-xs font-extrabold text-white">
                <Clock className="h-3.5 w-3.5 text-[#FFCA62]" /> {mins}:{secs}
              </span>
            )}
            <button onClick={onClose} className="cursor-pointer rounded-xl bg-white p-2 text-[#647084]">
              <X className="h-4 w-4" />
            </button>
          </div>
        </div>

        {finished ? (
          <div className="space-y-4 rounded-3xl border border-[#EAE3D5] bg-white p-6 text-center">
            <div className="flex justify-center">
              <HankoStamp
                text={totalScore >= 8 ? '合格' : '努力'}
                size={58}
                color={totalScore >= 8 ? '#237A57' : '#D94E41'}
              />
            </div>
            <div className="text-2xl font-black text-[#14213D]">
              Điểm số: {totalScore} / {questions.length}
            </div>
            <div className="inline-flex items-center gap-1 rounded-full bg-[#E09F3E]/15 px-3 py-1 text-xs font-extrabold text-[#B87A1E]">
              <Sparkles className="h-3.5 w-3.5" /> +{20 + totalScore * 5} XP thưởng
            </div>

            <div className="grid grid-cols-2 gap-2.5 pt-2 text-left">
              {Object.entries(sectionBreakdown).map(([sec, stat]) => (
                <div
                  key={sec}
                  className="rounded-2xl border border-[#EAE3D5] bg-[#FAF8F3] p-3"
                >
                  <div className="text-xs font-bold text-[#647084]">{sec}</div>
                  <div className="mt-0.5 text-base font-black text-[#14213D]">
                    {stat.correct} / {stat.total}
                  </div>
                </div>
              ))}
            </div>

            <button
              onClick={resetExam}
              className="mt-2 inline-flex cursor-pointer items-center gap-2 rounded-2xl bg-[#D94E41] px-5 py-3 text-sm font-extrabold text-white"
            >
              <RotateCcw className="h-4 w-4" /> Làm đề thi mới
            </button>
          </div>
        ) : (
          current && (
            <div className="space-y-4">
              <div className="flex items-center justify-between text-xs font-bold text-[#647084]">
                <span className="rounded-full bg-[#14213D]/10 px-2.5 py-0.5 text-[#14213D]">
                  Phần: {current.section}
                </span>
                <span>
                  Câu {idx + 1} / {questions.length}
                </span>
              </div>

              <div className="rounded-3xl border border-[#EAE3D5] bg-white p-6 text-center shadow-xs">
                <div className="font-jp text-2xl font-black text-[#14213D] md:text-3xl">
                  {current.prompt}
                </div>
                {current.subPrompt && (
                  <div className="mt-1.5 font-jp text-sm text-[#647084]">{current.subPrompt}</div>
                )}
                {current.audioText && (
                  <button
                    onClick={() => speakJapanese(current.audioText!, 0.72)}
                    className="mt-3 inline-flex cursor-pointer items-center gap-1.5 rounded-full bg-[#14213D] px-4 py-1.5 text-xs font-bold text-white"
                  >
                    <Volume2 className="h-3.5 w-3.5" /> Nghe phát âm
                  </button>
                )}
              </div>

              <div className="space-y-2">
                {current.options.map((opt) => {
                  const chosen = answers[idx] === opt;
                  return (
                    <button
                      key={opt}
                      onClick={() => {
                        const nextAnswers = { ...answers, [idx]: opt };
                        setAnswers(nextAnswers);
                        if (idx + 1 < questions.length) {
                          setIdx(idx + 1);
                        } else {
                          finishExam(nextAnswers);
                        }
                      }}
                      className={`w-full cursor-pointer rounded-2xl border-2 px-4 py-3 text-sm font-bold transition ${
                        chosen
                          ? 'border-[#14213D] bg-[#14213D]/8 text-[#14213D]'
                          : 'border-[#EAE3D5] bg-white text-[#14213D] hover:border-[#14213D]/40'
                      }`}
                    >
                      {opt}
                    </button>
                  );
                })}
              </div>
            </div>
          )
        )}
      </div>
    </div>
  );
};

const ConjugationModal: React.FC<{
  onEarnedXp: () => void;
  onClose: () => void;
}> = ({ onEarnedXp, onClose }) => {
  const [tab, setTab] = useState<'drill' | 'table'>('drill');
  const [questions, setQuestions] = useState(() => buildConjugationDrill(8));
  const [idx, setIdx] = useState(0);
  const [picked, setPicked] = useState<string | null>(null);
  const [score, setScore] = useState(0);
  const [combo, setCombo] = useState(0);
  const [earnedXp, setEarnedXp] = useState(0);

  const current = questions[idx];

  const handlePick = (opt: string) => {
    if (!current || picked) return;
    setPicked(opt);
    const ok = opt === current.answer;
    if (ok) {
      const nextCombo = combo + 1;
      const gain = 10 + Math.min(8, nextCombo * 2);
      setScore((s) => s + 1);
      setCombo(nextCombo);
      setEarnedXp((x) => x + gain);
      addBonusXp(gain);
      onEarnedXp();
      playFeedbackTone(idx + 1 >= questions.length ? 'finish' : nextCombo >= 3 ? 'combo' : 'correct');
    } else {
      setCombo(0);
      playFeedbackTone(idx + 1 >= questions.length ? 'finish' : 'wrong');
    }
    speakJapanese(current.answer, 0.78);
  };

  const resetDrill = () => {
    setQuestions(buildConjugationDrill(8));
    setIdx(0);
    setPicked(null);
    setScore(0);
    setCombo(0);
    setEarnedXp(0);
  };

  return (
    <div className="fixed inset-0 z-50 flex items-center justify-center bg-[#14213D]/55 p-4 backdrop-blur-xs">
      <div className="flex max-h-[90vh] w-full max-w-2xl flex-col overflow-hidden rounded-[28px] border border-[#EAE3D5] bg-[#F6F3EC] p-6 shadow-2xl">
        <div className="mb-4 flex items-center justify-between gap-3">
          <div>
            <h3 className="text-lg font-black text-[#14213D]">Luyện chia thể Động từ (N5 → N4)</h3>
            <p className="text-xs font-medium text-[#647084]">
              Cầu nối cốt lõi giữa N5 và N4: nắm chắc thể て, ない, た và thể Khả năng.
            </p>
          </div>
          <button onClick={onClose} className="cursor-pointer rounded-xl bg-white p-2 text-[#647084]">
            <X className="h-4 w-4" />
          </button>
        </div>

        <div className="mb-4 inline-flex self-start rounded-2xl border border-[#EAE3D5] bg-white p-1">
          <button
            onClick={() => setTab('drill')}
            className={`cursor-pointer rounded-xl px-4 py-1.5 text-xs font-extrabold transition ${
              tab === 'drill' ? 'bg-[#14213D] text-white' : 'text-[#647084]'
            }`}
          >
            Luyện tập nhanh (8 câu)
          </button>
          <button
            onClick={() => setTab('table')}
            className={`cursor-pointer rounded-xl px-4 py-1.5 text-xs font-extrabold transition ${
              tab === 'table' ? 'bg-[#14213D] text-white' : 'text-[#647084]'
            }`}
          >
            Bảng tra 3 nhóm ({CONJUGATION_ENTRIES.length} động từ)
          </button>
        </div>

        {tab === 'table' ? (
          <div className="flex-1 space-y-2.5 overflow-y-auto pr-1">
            {CONJUGATION_ENTRIES.map((e) => (
              <div key={e.id} className="rounded-2xl border border-[#EAE3D5] bg-white p-4">
                <div className="flex flex-wrap items-center justify-between gap-2">
                  <div className="flex items-baseline gap-2">
                    <span className="font-jp text-lg font-black text-[#14213D]">{e.dictionary}</span>
                    <span className="font-jp text-xs text-[#647084]">({e.reading})</span>
                    <span className="text-sm font-bold text-[#D94E41]">— {e.meaningVi}</span>
                  </div>
                  <span className="rounded-full bg-[#14213D]/8 px-2.5 py-0.5 text-[10px] font-extrabold text-[#14213D]">
                    {e.group}
                  </span>
                </div>
                <div className="mt-2.5 grid grid-cols-2 gap-2 text-xs sm:grid-cols-5">
                  <div className="rounded-xl bg-[#FAF8F3] p-2">
                    <div className="text-[10px] font-bold text-[#647084]">ます</div>
                    <div className="font-jp font-black text-[#14213D]">{e.masu}</div>
                  </div>
                  <div className="rounded-xl bg-[#FAF8F3] p-2">
                    <div className="text-[10px] font-bold text-[#647084]">Thể て</div>
                    <div className="font-jp font-black text-[#237A57]">{e.te}</div>
                  </div>
                  <div className="rounded-xl bg-[#FAF8F3] p-2">
                    <div className="text-[10px] font-bold text-[#647084]">Thể ない</div>
                    <div className="font-jp font-black text-[#D94E41]">{e.nai}</div>
                  </div>
                  <div className="rounded-xl bg-[#FAF8F3] p-2">
                    <div className="text-[10px] font-bold text-[#647084]">Thể た</div>
                    <div className="font-jp font-black text-[#14213D]">{e.ta}</div>
                  </div>
                  <div className="rounded-xl bg-[#FAF8F3] p-2">
                    <div className="text-[10px] font-bold text-[#647084]">Khả năng</div>
                    <div className="font-jp font-black text-[#9A6310]">{e.potential}</div>
                  </div>
                </div>
                <div className="mt-2 text-xs text-[#647084]">Mẹo: {e.tipVi}</div>
              </div>
            ))}
          </div>
        ) : idx >= questions.length ? (
          <div className="rounded-3xl border border-[#EAE3D5] bg-white p-8 text-center">
            <div className="mb-3 flex justify-center">
              <HankoStamp text="活用" size={56} color="#237A57" />
            </div>
            <div className="text-xl font-black text-[#14213D]">
              Hoàn thành: {score} / {questions.length}
            </div>
            <div className="mt-2 inline-flex items-center gap-1 rounded-full bg-[#E09F3E]/15 px-3 py-1 text-xs font-extrabold text-[#B87A1E]">
              <Sparkles className="h-3.5 w-3.5" /> +{earnedXp} XP
            </div>
            <div>
              <button
                onClick={resetDrill}
                className="mt-5 inline-flex cursor-pointer items-center gap-2 rounded-2xl bg-[#D94E41] px-5 py-3 text-sm font-extrabold text-white"
              >
                <RotateCcw className="h-4 w-4" /> Luyện lượt mới
              </button>
            </div>
          </div>
        ) : (
          <div className="space-y-4">
            <div className="flex justify-between text-xs font-bold text-[#647084]">
              <span>
                Câu {idx + 1} / {questions.length}
              </span>
              <span>
                Điểm: {score} • +{earnedXp} XP
              </span>
            </div>

            <div className="rounded-3xl border border-[#EAE3D5] bg-white p-6 text-center">
              <span className="rounded-full bg-[#14213D]/8 px-3 py-1 text-[11px] font-extrabold text-[#14213D]">
                {current.entry.group} • {current.entry.meaningVi}
              </span>
              <div className="mt-3 font-jp text-4xl font-black text-[#14213D]">
                {current.entry.dictionary}
              </div>
              <div className="mt-1 font-jp text-sm text-[#647084]">
                ({current.entry.reading}) — Thể ます: {current.entry.masu}
              </div>
              <div className="mt-3 text-sm font-extrabold text-[#D94E41]">
                Đổi sang: {current.promptLabel}
              </div>
            </div>

            <div className="grid grid-cols-2 gap-2.5">
              {current.options.map((opt) => {
                const isAnswer = opt === current.answer;
                const isPicked = opt === picked;
                let cls = 'border-[#EAE3D5] bg-white text-[#14213D]';
                if (picked) {
                  if (isAnswer) cls = 'border-[#237A57] bg-[#237A57]/12 text-[#237A57]';
                  else if (isPicked) cls = 'border-[#D94E41] bg-[#D94E41]/12 text-[#D94E41]';
                }
                return (
                  <button
                    key={opt}
                    disabled={Boolean(picked)}
                    onClick={() => handlePick(opt)}
                    className={`cursor-pointer rounded-2xl border-2 px-4 py-3 font-jp text-base font-black transition ${cls}`}
                  >
                    {opt}
                  </button>
                );
              })}
            </div>

            {picked && (
              <div className="space-y-3">
                <div className="rounded-2xl bg-white p-3 text-xs font-medium text-[#647084]">
                  Mẹo: {current.entry.tipVi}
                </div>
                <button
                  onClick={() => {
                    setIdx((i) => i + 1);
                    setPicked(null);
                  }}
                  className="w-full cursor-pointer rounded-2xl bg-[#14213D] py-3 text-sm font-extrabold text-white"
                >
                  {idx + 1 === questions.length ? 'Xem tổng kết' : 'Câu tiếp theo'}
                </button>
              </div>
            )}
          </div>
        )}
      </div>
    </div>
  );
};
