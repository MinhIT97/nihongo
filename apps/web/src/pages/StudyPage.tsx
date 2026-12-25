import React, { useEffect, useMemo, useRef, useState } from 'react';
import { BookOpenCheck, Brush, ChevronLeft, ChevronRight, CloudUpload, Eye, EyeOff, Flame, FolderKanban, Gauge, LayoutGrid, Lightbulb, Pin, Play, RefreshCw, RotateCw, Search, Sparkles, Trash2, Undo2, Volume2, X } from 'lucide-react';
import { HankoStamp } from '../components/JapaneseArt';
import { useApp } from '../context/appContextDef';
import { previewIntervalLabel, SRS_RATINGS, type SrsRating, type SrsScheduleState } from '../lib/fsrs';
import { playFeedbackTone } from '../lib/gamification';
import { buildStudyQueue, buildWeakStudyQueue, computeTopicSummaries, makeTopicPinId, recordCardReview } from '../lib/store';
import type { JlptLevel } from '../lib/jlptLevels';
import { speakJapanese } from '../lib/tts';
import type { KanjiItem, VocabItem } from '../types/japanese';

export const StudyPage: React.FC<{
  initialSessionType?: 'vocab' | 'kanji' | 'weak' | null;
  initialTopic?: string | null;
  initialLesson?: number | null;
  onOpenLevelPicker?: () => void;
  onClearInitialSession?: () => void;
}> = ({
  initialSessionType,
  initialTopic = null,
  initialLesson = null,
  onOpenLevelPicker,
  onClearInitialSession,
}) => {
  const { content, settings, activeLevel, setActiveLevel, summary, pinnedItems, togglePin, refreshSummary, syncNow } = useApp();
  const [mode, setMode] = useState<'vocab' | 'kanji'>(
    initialSessionType === 'kanji' ? 'kanji' : 'vocab'
  );
  const [viewLayout, setViewLayout] = useState<'topics' | 'list'>('topics');
  const [search, setSearch] = useState('');
  const [lesson, setLesson] = useState<number | null>(null);
  const [selectedKanjiTopic, setSelectedKanjiTopic] = useState<string | null>(null);
  const [expandedVocabId, setExpandedVocabId] = useState<string | null>(null);
  const [activeKanji, setActiveKanji] = useState<KanjiItem | null>(null);
  const [practiceKanjiList, setPracticeKanjiList] = useState<KanjiItem[] | null>(null);
  const [practiceKanjiIdx, setPracticeKanjiIdx] = useState(0);
  const [previewTopic, setPreviewTopic] = useState<{
    type: 'vocab' | 'kanji';
    topic: string;
    lesson?: number | null;
  } | null>(null);
  const [sessionConfig, setSessionConfig] = useState<{
    type: 'vocab' | 'kanji' | 'weak';
    lesson?: number | null;
    topic?: string | null;
    label?: string;
  } | null>(
    initialSessionType
      ? {
          type: initialSessionType,
          topic: initialTopic,
          lesson: initialLesson,
          label:
            initialSessionType === 'weak'
              ? 'Ôn cấp tốc thẻ hay quên'
              : initialTopic ?? undefined,
        }
      : null
  );

  const levelVocabs = useMemo(
    () => content.vocabularies.filter((v) => v.jlpt_level === activeLevel),
    [content.vocabularies, activeLevel]
  );
  const levelKanjis = useMemo(
    () => content.kanjis.filter((k) => k.jlpt_level === activeLevel),
    [content.kanjis, activeLevel]
  );

  const topicSummaries = useMemo(() => {
    void summary.todayReviews;
    void summary.masteredCount;
    void summary.weakCount;
    return computeTopicSummaries(content, mode, activeLevel);
  }, [activeLevel, content, mode, summary.todayReviews, summary.masteredCount, summary.weakCount]);

  const relatedVocabsForActiveKanji = useMemo(() => {
    if (!activeKanji) return [] as VocabItem[];
    return content.vocabularies.filter(
      (v) =>
        v.word.includes(activeKanji.character) ||
        v.kanji_refs.includes(activeKanji.character)
    );
  }, [activeKanji, content.vocabularies]);

  const lessonsWithTopics = useMemo(() => {
    const map = new Map<number, string>();
    for (const v of levelVocabs) {
      if (!map.has(v.lesson_number)) {
        map.set(v.lesson_number, v.topic);
      }
    }
    return Array.from(map.entries()).sort((a, b) => a[0] - b[0]);
  }, [levelVocabs]);

  const kanjiTopics = useMemo(
    () => Array.from(new Set(levelKanjis.map((k) => k.topic ?? 'Khác'))),
    [levelKanjis]
  );

  const filteredVocabs = useMemo(() => {
    const q = search.trim().toLowerCase();
    return levelVocabs.filter((v) => {
      if (lesson !== null && v.lesson_number !== lesson) return false;
      if (!q) return true;
      return (
        v.word.toLowerCase().includes(q) ||
        v.reading.toLowerCase().includes(q) ||
        v.romaji.toLowerCase().includes(q) ||
        v.meaning_vi.toLowerCase().includes(q) ||
        v.topic.toLowerCase().includes(q)
      );
    });
  }, [levelVocabs, lesson, search]);

  const filteredKanjis = useMemo(() => {
    const q = search.trim().toLowerCase();
    return levelKanjis.filter((k) => {
      if (selectedKanjiTopic && (k.topic ?? 'Khác') !== selectedKanjiTopic) return false;
      if (!q) return true;
      return (
        k.character.includes(q) ||
        k.han_viet.toLowerCase().includes(q) ||
        k.meaning_vi.toLowerCase().includes(q) ||
        (k.topic ?? '').toLowerCase().includes(q)
      );
    });
  }, [levelKanjis, selectedKanjiTopic, search]);

  if (sessionConfig) {
    return (
      <FlashcardSessionView
        itemType={sessionConfig.type}
        jlptLevel={activeLevel}
        lessonNumber={sessionConfig.lesson ?? null}
        topic={sessionConfig.topic ?? null}
        sessionLabel={sessionConfig.label}
        onClose={() => {
          setSessionConfig(null);
          onClearInitialSession?.();
        }}
        onSync={syncNow}
        isLoggedIn={Boolean(settings.token)}
        showFurigana={settings.showFurigana}
        showRomaji={settings.showRomaji}
        onReviewed={refreshSummary}
      />
    );
  }

  return (
    <div className="space-y-5">
      <div className="flex flex-wrap items-center justify-between gap-3">
        <div>
          <div className="flex items-center gap-2.5">
            <h1 className="text-2xl font-black text-[#14213D]">Từ vựng & Kanji {activeLevel}</h1>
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
            Học chia theo từng chủ đề thực tế kết hợp Flashcard lặp lại ngắt quãng FSRS.
          </p>
        </div>

        <div className="flex flex-wrap gap-2">
          {summary.weakCount > 0 && (
            <button
              onClick={() => setSessionConfig({ type: 'weak', label: 'Ôn cấp tốc thẻ hay quên' })}
              className="inline-flex cursor-pointer items-center gap-2 rounded-2xl border border-[#E09F3E]/50 bg-[#E09F3E]/12 px-4 py-3 text-sm font-extrabold text-[#B87A1E] transition hover:bg-[#E09F3E]/20"
            >
              <RefreshCw className="h-4 w-4" />
              Từ hay quên ({summary.weakCount})
            </button>
          )}
          <button
            onClick={() => setSessionConfig({ type: mode })}
            className="inline-flex cursor-pointer items-center gap-2 rounded-2xl bg-[#D94E41] px-5 py-3 text-sm font-extrabold text-white shadow-lg shadow-[#D94E41]/25 transition hover:brightness-110 active:scale-[0.98]"
          >
            <StyleIconFallback />
            {mode === 'vocab'
              ? `Ôn toàn bộ Từ vựng (${summary.dueVocabCount} đến hạn)`
              : `Ôn toàn bộ Kanji (${summary.dueKanjiCount} đến hạn)`}
          </button>
        </div>
      </div>

      {/* Mode + View Layout Toggle */}
      <div className="flex flex-wrap items-center justify-between gap-3">
        <div className="inline-flex shrink-0 rounded-2xl border border-[#EAE3D5] bg-white p-1 shadow-xs">
          {(['vocab', 'kanji'] as const).map((m) => (
            <button
              key={m}
              onClick={() => setMode(m)}
              className={`cursor-pointer rounded-xl px-5 py-2 text-sm font-bold transition ${
                mode === m ? 'bg-[#14213D] text-white' : 'text-[#647084] hover:text-[#14213D]'
              }`}
            >
              {m === 'vocab' ? `Từ vựng (${levelVocabs.length})` : `Kanji (${levelKanjis.length})`}
            </button>
          ))}
        </div>

        <div className="inline-flex rounded-2xl border border-[#EAE3D5] bg-white p-1 shadow-xs">
          <button
            onClick={() => setViewLayout('topics')}
            className={`inline-flex cursor-pointer items-center gap-1.5 rounded-xl px-3.5 py-2 text-xs font-bold transition ${
              viewLayout === 'topics' ? 'bg-[#D94E41]/12 text-[#D94E41]' : 'text-[#647084]'
            }`}
          >
            <FolderKanban className="h-3.5 w-3.5" /> Theo Chủ đề
          </button>
          <button
            onClick={() => setViewLayout('list')}
            className={`inline-flex cursor-pointer items-center gap-1.5 rounded-xl px-3.5 py-2 text-xs font-bold transition ${
              viewLayout === 'list' ? 'bg-[#D94E41]/12 text-[#D94E41]' : 'text-[#647084]'
            }`}
          >
            <LayoutGrid className="h-3.5 w-3.5" /> Danh sách
          </button>
        </div>
      </div>

      {levelVocabs.length === 0 && levelKanjis.length === 0 ? (
        <div className="rounded-3xl border border-[#EAE3D5] bg-white p-10 text-center shadow-xs">
          <HankoStamp text={activeLevel} size={54} color="#D94E41" />
          <h2 className="mt-4 text-lg font-black text-[#14213D]">
            Gói Từ vựng & Kanji {activeLevel} chưa có dữ liệu
          </h2>
          <p className="mt-1 text-sm text-[#647084]">
            Hệ thống đã sẵn sàng cho {activeLevel}. Hiện bạn có thể tiếp tục học trọn bộ JLPT N5.
          </p>
          <button
            onClick={() => setActiveLevel('N5')}
            className="mt-4 cursor-pointer rounded-2xl bg-[#D94E41] px-5 py-2.5 text-xs font-extrabold text-white"
          >
            Quay về JLPT N5
          </button>
        </div>
      ) : viewLayout === 'topics' ? (
        <div className="grid gap-4 sm:grid-cols-2 lg:grid-cols-3">
          {topicSummaries.map((item, idx) => {
            const pct = item.totalCount > 0 ? Math.round((item.startedCount / item.totalCount) * 100) : 0;
            const pinId = makeTopicPinId(mode, item.topic);
            const isPinned = pinnedItems.includes(pinId);
            return (
              <div
                key={item.topic}
                className="flex flex-col justify-between rounded-3xl border border-[#EAE3D5] bg-white p-5 shadow-xs transition hover:-translate-y-0.5 hover:shadow-md"
              >
                <div>
                  <div className="flex items-start justify-between gap-3">
                    <div className="flex h-12 w-12 shrink-0 items-center justify-center rounded-2xl bg-[#14213D]/8 font-jp text-lg font-black text-[#14213D]">
                      {item.sampleChar}
                    </div>
                    <div className="flex flex-wrap items-center justify-end gap-1.5">
                      {item.lessonNumber && (
                        <span className="rounded-full bg-[#14213D]/8 px-2.5 py-0.5 text-[11px] font-extrabold text-[#14213D]">
                          Bài {item.lessonNumber}
                        </span>
                      )}
                      <span className="rounded-full bg-[#F6F3EC] px-2.5 py-0.5 text-[11px] font-bold text-[#647084]">
                        {item.totalCount} {mode === 'vocab' ? 'từ' : 'chữ'}
                      </span>
                      <button
                        onClick={() => togglePin(pinId)}
                        title={isPinned ? 'Bỏ ghim khỏi Trang chủ' : 'Ghim lên Trang chủ'}
                        className={`cursor-pointer rounded-full p-1.5 transition ${
                          isPinned
                            ? 'bg-[#D94E41]/15 text-[#D94E41]'
                            : 'bg-[#14213D]/6 text-[#647084] hover:text-[#14213D]'
                        }`}
                      >
                        <Pin className="h-3.5 w-3.5" />
                      </button>
                    </div>
                  </div>

                  <h3 className="mt-3.5 text-base font-extrabold text-[#14213D]">{item.topic}</h3>

                  <div className="mt-2.5 space-y-1.5">
                    <div className="flex justify-between text-xs font-semibold text-[#647084]">
                      <span>Đã học {item.startedCount}/{item.totalCount}</span>
                      {item.dueCount > 0 ? (
                        <span className="font-bold text-[#D94E41]">{item.dueCount} cần ôn</span>
                      ) : (
                        <span className="font-bold text-[#237A57]">{pct}%</span>
                      )}
                    </div>
                    <div className="h-1.5 w-full overflow-hidden rounded-full bg-[#14213D]/8">
                      <div
                        className="h-full rounded-full bg-[#237A57] transition-all"
                        style={{ width: `${pct}%` }}
                      />
                    </div>
                  </div>
                </div>

                <div className="mt-4 flex gap-2">
                  <button
                    onClick={() =>
                      setPreviewTopic({
                        type: mode,
                        topic: item.topic,
                        lesson: mode === 'vocab' ? item.lessonNumber ?? null : null,
                      })
                    }
                    className="inline-flex flex-1 cursor-pointer items-center justify-center gap-1 rounded-xl border border-[#237A57]/25 bg-[#237A57]/10 py-2 text-xs font-extrabold text-[#237A57] hover:bg-[#237A57]/18"
                  >
                    <BookOpenCheck className="h-3.5 w-3.5" /> Làm quen
                  </button>
                  <button
                    onClick={() => {
                      if (mode === 'vocab') {
                        setLesson(item.lessonNumber ?? null);
                      } else {
                        setSelectedKanjiTopic(item.topic);
                      }
                      setSearch('');
                      setViewLayout('list');
                    }}
                    className="cursor-pointer rounded-xl border border-[#EAE3D5] bg-[#F6F3EC] px-3 py-2 text-xs font-bold text-[#14213D] hover:bg-[#EAE3D5]/60"
                  >
                    Xem
                  </button>
                  <button
                    onClick={() =>
                      setSessionConfig({
                        type: mode,
                        lesson: mode === 'vocab' ? item.lessonNumber ?? null : null,
                        topic: item.topic,
                        label: `${idx + 1}. ${item.topic}`,
                      })
                    }
                    className="inline-flex flex-1 cursor-pointer items-center justify-center gap-1 rounded-xl bg-[#D94E41] py-2 text-xs font-extrabold text-white hover:brightness-110"
                  >
                    <Play className="h-3.5 w-3.5 fill-current" /> Học SRS
                  </button>
                </div>
              </div>
            );
          })}
        </div>
      ) : (
        <>
          <div className="relative">
            <Search className="pointer-events-none absolute top-1/2 left-4 h-4 w-4 -translate-y-1/2 text-[#647084]" />
            <input
              value={search}
              onChange={(e) => setSearch(e.target.value)}
              placeholder={
                mode === 'vocab'
                  ? 'Tìm từ tiếng Nhật, chủ đề, romaji hoặc nghĩa...'
                  : 'Tìm chữ Kanji, chủ đề, âm Hán-Việt hoặc nghĩa...'
              }
              className="w-full rounded-2xl border border-[#EAE3D5] bg-white py-2.5 pr-4 pl-10 text-sm outline-none focus:border-[#14213D]"
            />
          </div>

          {mode === 'vocab' ? (
            <div className="flex flex-wrap gap-2">
              <button
                onClick={() => setLesson(null)}
                className={`cursor-pointer rounded-xl border px-3.5 py-1.5 text-xs font-bold transition ${
                  lesson === null
                    ? 'border-[#14213D] bg-[#14213D] text-white'
                    : 'border-[#EAE3D5] bg-white text-[#647084]'
                }`}
              >
                Tất cả chủ đề
              </button>
              {lessonsWithTopics.map(([num, topicName]) => (
                <button
                  key={num}
                  onClick={() => setLesson(num)}
                  className={`cursor-pointer rounded-xl border px-3.5 py-1.5 text-xs font-bold transition ${
                    lesson === num
                      ? 'border-[#14213D] bg-[#14213D] text-white'
                      : 'border-[#EAE3D5] bg-white text-[#647084]'
                  }`}
                >
                  Bài {num} • {topicName}
                </button>
              ))}
            </div>
          ) : (
            <div className="flex flex-wrap gap-2">
              <button
                onClick={() => setSelectedKanjiTopic(null)}
                className={`cursor-pointer rounded-xl border px-3.5 py-1.5 text-xs font-bold transition ${
                  selectedKanjiTopic === null
                    ? 'border-[#14213D] bg-[#14213D] text-white'
                    : 'border-[#EAE3D5] bg-white text-[#647084]'
                }`}
              >
                Tất cả chủ đề
              </button>
              {kanjiTopics.map((topicName) => (
                <button
                  key={topicName}
                  onClick={() => setSelectedKanjiTopic(topicName)}
                  className={`cursor-pointer rounded-xl border px-3.5 py-1.5 text-xs font-bold transition ${
                    selectedKanjiTopic === topicName
                      ? 'border-[#14213D] bg-[#14213D] text-white'
                      : 'border-[#EAE3D5] bg-white text-[#647084]'
                  }`}
                >
                  {topicName}
                </button>
              ))}
            </div>
          )}

          {mode === 'vocab' ? (
            <div className="grid gap-3 md:grid-cols-2">
              {filteredVocabs.map((v) => {
                const expanded = expandedVocabId === v.id;
                return (
                  <div
                    key={v.id}
                    onClick={() => {
                      setExpandedVocabId(expanded ? null : v.id);
                      speakJapanese(v.reading);
                    }}
                    className="cursor-pointer rounded-2xl border border-[#EAE3D5] bg-white p-4 shadow-xs transition hover:border-[#14213D]/30 hover:shadow-sm"
                  >
                    <div className="flex items-start justify-between gap-3">
                      <div>
                        <div className="flex flex-wrap items-baseline gap-2">
                          <span className="font-jp text-xl font-black text-[#14213D]">{v.word}</span>
                          {settings.showFurigana && v.reading !== v.word && (
                            <span className="font-jp text-sm font-medium text-[#647084]">{v.reading}</span>
                          )}
                        </div>
                        <div className="mt-1 text-sm font-bold text-[#D94E41]">{v.meaning_vi}</div>
                        <div className="mt-2 flex flex-wrap items-center gap-2 text-xs text-[#647084]">
                          <span className="rounded-full bg-[#14213D]/8 px-2.5 py-0.5 font-bold text-[#14213D]">
                            {v.topic}
                          </span>
                          <span>{v.part_of_speech}</span>
                        </div>
                      </div>
                      <button
                        onClick={(e) => {
                          e.stopPropagation();
                          speakJapanese(v.reading);
                        }}
                        className="cursor-pointer rounded-xl bg-[#14213D]/8 p-2.5 text-[#14213D] hover:bg-[#14213D]/15"
                      >
                        <Volume2 className="h-4 w-4" />
                      </button>
                    </div>

                    {expanded && v.example_ja && (
                      <div className="mt-3 rounded-xl border-l-4 border-[#D94E41] bg-[#14213D]/4 p-3 text-sm">
                        <div className="flex items-center justify-between gap-2">
                          <span className="font-jp font-bold text-[#14213D]">{v.example_ja}</span>
                          <button
                            onClick={(e) => {
                              e.stopPropagation();
                              speakJapanese(v.example_ja!);
                            }}
                            className="cursor-pointer rounded-lg p-1 text-[#14213D] hover:bg-[#14213D]/10"
                          >
                            <Volume2 className="h-4 w-4" />
                          </button>
                        </div>
                        {settings.showFurigana && v.example_furigana && (
                          <div className="font-jp text-xs text-[#647084]">{v.example_furigana}</div>
                        )}
                        {v.example_vi && <div className="mt-1 text-xs font-medium text-[#14213D]">{v.example_vi}</div>}
                      </div>
                    )}
                  </div>
                );
              })}
            </div>
          ) : (
            <div className="grid grid-cols-2 gap-3 sm:grid-cols-4 md:grid-cols-6">
              {filteredKanjis.map((k) => (
                <button
                  key={k.id}
                  onClick={() => setActiveKanji(k)}
                  className="flex cursor-pointer flex-col items-center rounded-2xl border border-[#EAE3D5] bg-white p-3.5 text-center shadow-xs transition hover:-translate-y-0.5 hover:border-[#D94E41]/50 hover:shadow-md"
                >
                  <div className="flex w-full items-center justify-between text-[10px] font-bold">
                    <span className="text-[#14213D]">{k.jlpt_level}</span>
                    <span className="text-[#647084]">{k.stroke_count}画</span>
                  </div>
                  <div className="my-2 font-jp text-4xl font-black text-[#14213D]">{k.character}</div>
                  <div className="text-xs font-extrabold text-[#D94E41]">{k.han_viet}</div>
                  <div className="line-clamp-1 text-xs text-[#647084]">{k.meaning_vi}</div>
                </button>
              ))}
            </div>
          )}
        </>
      )}

      {/* Kanji Detail Modal */}
      {activeKanji && (
        <div className="fixed inset-0 z-50 flex items-center justify-center bg-[#14213D]/55 p-4 backdrop-blur-xs">
          <div className="w-full max-w-lg rounded-[28px] border border-[#EAE3D5] bg-[#F6F3EC] p-6 shadow-2xl">
            <div className="flex items-start justify-between gap-4">
              <div className="flex items-center gap-4">
                <div className="flex h-20 w-20 items-center justify-center rounded-2xl bg-[#14213D] bg-linear-to-br from-[#14213D] to-[#223661] font-jp text-5xl font-black text-white">
                  {activeKanji.character}
                </div>
                <div>
                  <div className="text-xl font-black text-[#D94E41]">{activeKanji.han_viet}</div>
                  <div className="text-base font-bold text-[#14213D]">{activeKanji.meaning_vi}</div>
                  <div className="mt-1.5 flex flex-wrap gap-1.5 text-xs font-bold">
                    {activeKanji.topic && (
                      <span className="rounded-full bg-[#14213D]/10 px-2.5 py-0.5 text-[#14213D]">
                        {activeKanji.topic}
                      </span>
                    )}
                    <span className="rounded-full bg-[#237A57]/12 px-2.5 py-0.5 text-[#237A57]">
                      {activeKanji.stroke_count} nét
                    </span>
                    {activeKanji.radical && (
                      <span className="rounded-full bg-[#E09F3E]/15 px-2.5 py-0.5 text-[#B87A1E]">
                        Bộ {activeKanji.radical}
                      </span>
                    )}
                  </div>
                </div>
              </div>
              <button
                onClick={() => setActiveKanji(null)}
                className="cursor-pointer rounded-xl bg-white p-2 text-[#647084]"
              >
                <X className="h-4 w-4" />
              </button>
            </div>

            <div className="mt-4 flex flex-wrap gap-2">
              <button
                onClick={() => {
                  const list = filteredKanjis.length > 0 ? filteredKanjis : content.kanjis;
                  const idx = Math.max(0, list.findIndex((item) => item.id === activeKanji.id));
                  setActiveKanji(null);
                  setPracticeKanjiList(list);
                  setPracticeKanjiIdx(idx);
                }}
                className="inline-flex cursor-pointer items-center gap-2 rounded-xl bg-[#D94E41] px-4 py-2 text-xs font-extrabold text-white shadow-sm transition hover:brightness-110"
              >
                <Brush className="h-3.5 w-3.5" /> Tập viết chữ Kanji này
              </button>
              <button
                onClick={() =>
                  speakJapanese(activeKanji.examples[0]?.word ?? activeKanji.character, 0.72)
                }
                className="inline-flex cursor-pointer items-center gap-1.5 rounded-xl bg-white px-3.5 py-2 text-xs font-bold text-[#14213D]"
              >
                <Volume2 className="h-3.5 w-3.5" /> Nghe phát âm
              </button>
            </div>

            <div className="mt-4 space-y-3">
              <div className="rounded-2xl border border-[#EAE3D5] bg-white p-3.5 text-sm">
                {activeKanji.on_yomi.length > 0 && (
                  <div>
                    <span className="font-bold">Âm On:</span> {activeKanji.on_yomi.join('、 ')}
                  </div>
                )}
                {activeKanji.kun_yomi.length > 0 && (
                  <div>
                    <span className="font-bold">Âm Kun:</span> {activeKanji.kun_yomi.join('、 ')}
                  </div>
                )}
              </div>

              {activeKanji.mnemonic_vi && (
                <div className="flex gap-2.5 rounded-2xl border border-[#EAE3D5] bg-white p-3.5 text-sm">
                  <Lightbulb className="mt-0.5 h-4 w-4 shrink-0 text-[#E09F3E]" />
                  <span>{activeKanji.mnemonic_vi}</span>
                </div>
              )}

              {activeKanji.examples.length > 0 && (
                <div className="space-y-2">
                  <div className="text-xs font-extrabold uppercase tracking-wider text-[#647084]">
                    Từ ghép ví dụ
                  </div>
                  {activeKanji.examples.map((ex, i) => (
                    <div
                      key={i}
                      className="flex items-center justify-between rounded-xl border border-[#EAE3D5] bg-white px-3.5 py-2.5"
                    >
                      <div>
                        <span className="font-jp font-bold text-[#14213D]">
                          {ex.word} ({ex.reading})
                        </span>
                        <div className="text-xs text-[#647084]">{ex.meaning_vi}</div>
                      </div>
                      <button
                        onClick={() => speakJapanese(ex.word)}
                        className="cursor-pointer rounded-lg p-1.5 text-[#14213D] hover:bg-[#14213D]/10"
                      >
                        <Volume2 className="h-4 w-4" />
                      </button>
                    </div>
                  ))}
                </div>
              )}

              {relatedVocabsForActiveKanji.length > 0 && (
                <div className="space-y-2">
                  <div className="text-xs font-extrabold uppercase tracking-wider text-[#647084]">
                    Mạng lưới từ vựng Hán-Việt ({relatedVocabsForActiveKanji.length} từ trong bài)
                  </div>
                  <div className="max-h-36 space-y-1.5 overflow-y-auto pr-1">
                    {relatedVocabsForActiveKanji.slice(0, 6).map((v) => (
                      <div
                        key={v.id}
                        className="flex items-center justify-between rounded-xl border border-[#EAE3D5] bg-white px-3.5 py-2"
                      >
                        <div>
                          <div className="flex items-center gap-2">
                            <span className="font-jp text-sm font-black text-[#14213D]">{v.word}</span>
                            <span className="font-jp text-xs text-[#647084]">{v.reading}</span>
                            <span className="rounded bg-[#14213D]/8 px-1.5 py-0.5 text-[10px] font-bold text-[#14213D]">
                              {v.jlpt_level}
                            </span>
                          </div>
                          <div className="text-xs text-[#647084]">{v.meaning_vi}</div>
                        </div>
                        <button
                          onClick={() => speakJapanese(v.reading)}
                          className="cursor-pointer rounded-lg p-1.5 text-[#14213D] hover:bg-[#14213D]/10"
                        >
                          <Volume2 className="h-4 w-4" />
                        </button>
                      </div>
                    ))}
                  </div>
                </div>
              )}
            </div>
          </div>
        </div>
      )}

      {previewTopic && (
        <TopicPreviewModal
          type={previewTopic.type}
          topic={previewTopic.topic}
          vocabs={
            previewTopic.type === 'vocab'
              ? levelVocabs.filter((v) =>
                  previewTopic.lesson != null
                    ? v.lesson_number === previewTopic.lesson
                    : v.topic === previewTopic.topic
                )
              : []
          }
          kanjis={
            previewTopic.type === 'kanji'
              ? levelKanjis.filter((k) => (k.topic ?? 'Khác') === previewTopic.topic)
              : []
          }
          onClose={() => setPreviewTopic(null)}
          onStartSrs={() => {
            const cfg = previewTopic;
            setPreviewTopic(null);
            setSessionConfig({
              type: cfg.type,
              lesson: cfg.lesson ?? null,
              topic: cfg.topic,
              label: cfg.topic,
            });
          }}
        />
      )}

      {practiceKanjiList && (
        <KanjiPracticeModal
          items={practiceKanjiList}
          index={practiceKanjiIdx}
          onChangeIndex={setPracticeKanjiIdx}
          onClose={() => setPracticeKanjiList(null)}
        />
      )}
    </div>
  );
};

const KanjiPracticeModal: React.FC<{
  items: KanjiItem[];
  index: number;
  onChangeIndex: (i: number) => void;
  onClose: () => void;
}> = ({ items, index, onChangeIndex, onClose }) => {
  const kanji = items[index];
  const canvasRef = useRef<HTMLCanvasElement | null>(null);
  const [strokes, setStrokes] = useState<Array<Array<{ x: number; y: number }>>>([]);
  const [currentStroke, setCurrentStroke] = useState<Array<{ x: number; y: number }>>([]);
  const [drawing, setDrawing] = useState(false);
  const [showGuide, setShowGuide] = useState(true);
  const [inkColor, setInkColor] = useState('#14213D');

  const switchTo = (nextIdx: number) => {
    setStrokes([]);
    setCurrentStroke([]);
    onChangeIndex(nextIdx);
    const nextItem = items[nextIdx];
    if (nextItem) {
      speakJapanese(nextItem.examples[0]?.word ?? nextItem.character, 0.72);
    }
  };

  useEffect(() => {
    const canvas = canvasRef.current;
    if (!canvas) return;
    const ctx = canvas.getContext('2d');
    if (!ctx) return;
    const w = canvas.width;
    const h = canvas.height;
    ctx.clearRect(0, 0, w, h);

    ctx.save();
    ctx.strokeStyle = 'rgba(217, 78, 65, 0.22)';
    ctx.lineWidth = 1.5;
    ctx.setLineDash([7, 6]);
    ctx.beginPath();
    ctx.moveTo(w / 2, 0);
    ctx.lineTo(w / 2, h);
    ctx.moveTo(0, h / 2);
    ctx.lineTo(w, h / 2);
    ctx.stroke();
    ctx.restore();

    ctx.save();
    ctx.strokeStyle = inkColor;
    ctx.lineWidth = 11;
    ctx.lineCap = 'round';
    ctx.lineJoin = 'round';

    for (const stroke of [...strokes, currentStroke]) {
      if (stroke.length === 0) continue;
      if (stroke.length === 1) {
        ctx.fillStyle = inkColor;
        ctx.beginPath();
        ctx.arc(stroke[0].x, stroke[0].y, 5.5, 0, Math.PI * 2);
        ctx.fill();
        continue;
      }
      ctx.beginPath();
      ctx.moveTo(stroke[0].x, stroke[0].y);
      for (let i = 1; i < stroke.length; i++) {
        ctx.lineTo(stroke[i].x, stroke[i].y);
      }
      ctx.stroke();
    }
    ctx.restore();
  }, [strokes, currentStroke, inkColor]);

  if (!kanji) return null;

  const getPoint = (e: React.PointerEvent<HTMLCanvasElement>) => {
    const rect = e.currentTarget.getBoundingClientRect();
    return {
      x: (e.clientX - rect.left) * (e.currentTarget.width / rect.width),
      y: (e.clientY - rect.top) * (e.currentTarget.height / rect.height),
    };
  };

  return (
    <div className="fixed inset-0 z-50 flex items-center justify-center bg-[#14213D]/55 p-4 backdrop-blur-xs">
      <div className="w-full max-w-xl rounded-[28px] border border-[#EAE3D5] bg-[#F6F3EC] p-5 shadow-2xl md:p-6">
        <div className="mb-4 flex items-center justify-between gap-3">
          <div className="flex items-center gap-3">
            <div className="flex h-14 w-14 items-center justify-center rounded-2xl bg-[#14213D] font-jp text-3xl font-black text-white">
              {kanji.character}
            </div>
            <div>
              <div className="flex items-center gap-2">
                <span className="text-lg font-black text-[#D94E41]">{kanji.han_viet}</span>
                <span className="rounded-full bg-[#237A57]/12 px-2.5 py-0.5 text-xs font-bold text-[#237A57]">
                  {strokes.length}/{kanji.stroke_count} nét
                </span>
              </div>
              <div className="text-xs font-bold text-[#14213D]">{kanji.meaning_vi}</div>
            </div>
          </div>
          <div className="flex items-center gap-1.5">
            <button
              onClick={() => setShowGuide((g) => !g)}
              className="cursor-pointer rounded-xl bg-white p-2 text-[#14213D]"
              title={showGuide ? 'Ẩn chữ mẫu' : 'Hiện chữ mẫu'}
            >
              {showGuide ? <Eye className="h-4 w-4" /> : <EyeOff className="h-4 w-4" />}
            </button>
            <button
              onClick={() => speakJapanese(kanji.examples[0]?.word ?? kanji.character, 0.72)}
              className="cursor-pointer rounded-xl bg-white p-2 text-[#14213D]"
            >
              <Volume2 className="h-4 w-4" />
            </button>
            <button onClick={onClose} className="cursor-pointer rounded-xl bg-white p-2 text-[#647084]">
              <X className="h-4 w-4" />
            </button>
          </div>
        </div>

        <div className="relative mx-auto aspect-square w-full max-w-[330px] overflow-hidden rounded-3xl border-2 border-[#D8D0C0] bg-white shadow-inner">
          {showGuide && (
            <div className="pointer-events-none absolute inset-0 flex items-center justify-center font-jp text-[185px] font-black text-[#14213D]/12 select-none">
              {kanji.character}
            </div>
          )}
          <canvas
            ref={canvasRef}
            width={400}
            height={400}
            className="h-full w-full touch-none cursor-crosshair"
            onPointerDown={(e) => {
              e.currentTarget.setPointerCapture(e.pointerId);
              setDrawing(true);
              setCurrentStroke([getPoint(e)]);
            }}
            onPointerMove={(e) => {
              if (!drawing) return;
              setCurrentStroke((prev) => [...prev, getPoint(e)]);
            }}
            onPointerUp={() => {
              if (!drawing) return;
              setDrawing(false);
              if (currentStroke.length > 0) {
                setStrokes((prev) => [...prev, currentStroke]);
                setCurrentStroke([]);
              }
            }}
          />
        </div>

        <div className="mt-4 flex flex-wrap items-center justify-between gap-3">
          <div className="flex items-center gap-2">
            {['#14213D', '#1A1A1A', '#D94E41'].map((c) => (
              <button
                key={c}
                onClick={() => setInkColor(c)}
                className={`h-7 w-7 cursor-pointer rounded-full border-2 ${
                  inkColor === c ? 'border-[#E09F3E] scale-110' : 'border-transparent'
                }`}
                style={{ backgroundColor: c }}
              />
            ))}
          </div>

          <div className="flex items-center gap-2">
            <button
              onClick={() => setStrokes((s) => s.slice(0, -1))}
              className="inline-flex cursor-pointer items-center gap-1 rounded-xl border border-[#EAE3D5] bg-white px-3 py-2 text-xs font-bold text-[#14213D]"
            >
              <Undo2 className="h-3.5 w-3.5" /> Hoàn tác
            </button>
            <button
              onClick={() => {
                setStrokes([]);
                setCurrentStroke([]);
              }}
              className="inline-flex cursor-pointer items-center gap-1 rounded-xl border border-[#EAE3D5] bg-white px-3 py-2 text-xs font-bold text-[#D94E41]"
            >
              <Trash2 className="h-3.5 w-3.5" /> Xóa bảng
            </button>
          </div>
        </div>

        <div className="mt-4 flex items-center justify-between gap-3">
          <button
            disabled={index <= 0}
            onClick={() => switchTo(index - 1)}
            className="cursor-pointer rounded-2xl border border-[#EAE3D5] bg-white px-4 py-2.5 text-xs font-extrabold text-[#14213D] disabled:opacity-40"
          >
            ← Chữ trước
          </button>
          <span className="text-xs font-bold text-[#647084]">
            {index + 1} / {items.length}
          </span>
          <button
            disabled={index >= items.length - 1}
            onClick={() => switchTo(index + 1)}
            className="cursor-pointer rounded-2xl bg-[#14213D] px-4 py-2.5 text-xs font-extrabold text-white disabled:opacity-40"
          >
            Chữ sau →
          </button>
        </div>
      </div>
    </div>
  );
};

const StyleIconFallback = () => (
  <svg className="h-4 w-4" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2.2">
    <rect x="4" y="4" width="12" height="16" rx="2" />
    <path d="M16 7h2a2 2 0 0 1 2 2v11a2 2 0 0 1-2 2H9" />
  </svg>
);

const FlashcardSessionView: React.FC<{
  itemType: 'vocab' | 'kanji' | 'weak';
  jlptLevel: JlptLevel;
  lessonNumber: number | null;
  topic: string | null;
  sessionLabel?: string;
  onClose: () => void;
  onSync: () => Promise<string>;
  isLoggedIn: boolean;
  showFurigana: boolean;
  showRomaji: boolean;
  onReviewed: () => void;
}> = ({
  itemType,
  jlptLevel,
  lessonNumber,
  topic,
  sessionLabel,
  onClose,
  onSync,
  isLoggedIn,
  showFurigana,
  showRomaji,
  onReviewed,
}) => {
  const { content } = useApp();
  const [queue] = useState(() =>
    itemType === 'weak'
      ? buildWeakStudyQueue(content, 15, jlptLevel)
      : buildStudyQueue({ content, itemType, newLimit: 12, lessonNumber, topic, jlptLevel })
  );
  const [index, setIndex] = useState(0);
  const [revealed, setRevealed] = useState(false);
  const [correctCount, setCorrectCount] = useState(0);
  const [combo, setCombo] = useState(0);
  const [bestCombo, setBestCombo] = useState(0);
  const [sessionXp, setSessionXp] = useState(0);
  const [slowSpeech, setSlowSpeech] = useState(true);
  const [syncMsg, setSyncMsg] = useState<string | null>(null);
  const shownAtRef = React.useRef<number>(0);

  React.useEffect(() => {
    shownAtRef.current = Date.now();
  }, [index]);

  const current = queue[index];

  const speakCurrent = (item = current, slow = slowSpeech) => {
    if (!item) return;
    const rate = slow ? 0.65 : 0.95;
    if (item.vocab) speakJapanese(item.vocab.reading, rate);
    else if (item.kanji) {
      speakJapanese(item.kanji.examples[0]?.word ?? item.kanji.character, rate);
    }
  };

  const handleRate = (rating: SrsRating) => {
    if (!current) return;
    const startedAt = shownAtRef.current || Date.now();
    const sec = Math.min(120, Math.max(2, Math.round((Date.now() - startedAt) / 1000)));
    recordCardReview({
      itemType: current.itemType,
      itemId: current.itemId,
      currentState: current.scheduleState as SrsScheduleState,
      rating,
      studySeconds: sec,
    });
    if (rating !== 1) {
      const nextCombo = combo + 1;
      setCorrectCount((c) => c + 1);
      setCombo(nextCombo);
      setBestCombo((b) => Math.max(b, nextCombo));
      setSessionXp((x) => x + 12);
      if (index + 1 >= queue.length) {
        playFeedbackTone('finish');
      } else {
        playFeedbackTone(nextCombo >= 3 ? 'combo' : 'correct');
      }
    } else {
      setCombo(0);
      setSessionXp((x) => x + 5);
      playFeedbackTone(index + 1 >= queue.length ? 'finish' : 'wrong');
    }
    onReviewed();
    setRevealed(false);
    setIndex((i) => i + 1);
  };

  if (queue.length === 0) {
    return (
      <div className="mx-auto max-w-xl rounded-3xl border border-[#EAE3D5] bg-white p-10 text-center shadow-sm">
        <HankoStamp text="完了" size={56} color="#237A57" />
        <h2 className="mt-4 text-xl font-black text-[#14213D]">Không có thẻ nào đến hạn ôn!</h2>
        <button
          onClick={onClose}
          className="mt-5 cursor-pointer rounded-2xl bg-[#14213D] px-6 py-3 text-sm font-bold text-white"
        >
          Quay lại
        </button>
      </div>
    );
  }

  if (index >= queue.length) {
    return (
      <div className="mx-auto max-w-xl rounded-[28px] border border-[#EAE3D5] bg-white p-10 text-center shadow-md">
        <div className="flex justify-center">
          <HankoStamp text={'完了\nGOOD'} size={68} color="#237A57" />
        </div>
        <h2 className="mt-5 text-2xl font-black text-[#14213D]">Hoàn thành phiên ôn tập!</h2>
        <p className="mt-2 text-sm text-[#647084]">
          Đã học {queue.length} thẻ • Ghi nhớ tốt {correctCount}/{queue.length}
        </p>
        <div className="mt-3 flex flex-wrap justify-center gap-2">
          <span className="inline-flex items-center gap-1 rounded-full bg-[#E09F3E]/15 px-3 py-1 text-xs font-extrabold text-[#B87A1E]">
            <Sparkles className="h-3.5 w-3.5" /> +{sessionXp} XP
          </span>
          {bestCombo >= 2 && (
            <span className="inline-flex items-center gap-1 rounded-full bg-[#D94E41]/12 px-3 py-1 text-xs font-extrabold text-[#D94E41]">
              <Flame className="h-3.5 w-3.5" /> Combo cao nhất x{bestCombo}
            </span>
          )}
        </div>
        {syncMsg && (
          <div className="mt-3 rounded-xl bg-[#237A57]/12 px-4 py-2 text-xs font-bold text-[#237A57]">
            {syncMsg}
          </div>
        )}
        <div className="mt-6 flex flex-wrap justify-center gap-3">
          {isLoggedIn && (
            <button
              onClick={async () => {
                try {
                  const msg = await onSync();
                  setSyncMsg(msg);
                } catch (e) {
                  setSyncMsg(String(e));
                }
              }}
              className="inline-flex cursor-pointer items-center gap-2 rounded-2xl bg-[#D94E41] px-5 py-3 text-sm font-extrabold text-white"
            >
              <CloudUpload className="h-4 w-4" /> Đồng bộ tiến độ
            </button>
          )}
          <button
            onClick={onClose}
            className="cursor-pointer rounded-2xl border border-[#EAE3D5] bg-white px-5 py-3 text-sm font-bold text-[#14213D]"
          >
            Quay lại
          </button>
        </div>
      </div>
    );
  }

  const remaining = queue.length - index - 1;

  return (
    <div className="mx-auto max-w-2xl space-y-5">
      <div className="flex items-center justify-between gap-2">
        <button
          onClick={onClose}
          className="cursor-pointer rounded-xl border border-[#EAE3D5] bg-white px-3.5 py-2 text-xs font-bold text-[#14213D]"
        >
          ← Thoát
        </button>
        {sessionLabel && (
          <span className="truncate text-xs font-extrabold text-[#14213D]">{sessionLabel}</span>
        )}
        <div className="flex items-center gap-2">
          {combo >= 2 && (
            <span className="inline-flex items-center gap-1 rounded-full bg-[#D94E41]/12 px-2.5 py-1 text-xs font-extrabold text-[#D94E41]">
              <Flame className="h-3.5 w-3.5" /> x{combo}
            </span>
          )}
          <span className="rounded-full bg-[#E09F3E]/15 px-2.5 py-1 text-xs font-extrabold text-[#B87A1E]">
            +{sessionXp} XP
          </span>
        </div>
        <span className="shrink-0 rounded-full bg-[#14213D]/10 px-3.5 py-1 text-xs font-extrabold text-[#14213D]">
          {index + 1} / {queue.length}
        </span>
      </div>

      <div className="h-2 w-full overflow-hidden rounded-full bg-[#14213D]/10">
        <div
          className="h-full rounded-full bg-[#D94E41] transition-all duration-300"
          style={{ width: `${((index + 1) / queue.length) * 100}%` }}
        />
      </div>

      {/* Physical Deck Stack + 3D Flip Card */}
      <div className="perspective-1000 relative pb-3">
        {remaining >= 2 && (
          <div className="absolute inset-x-6 top-4 bottom-0 rounded-[28px] border border-[#EAE3D5] bg-white/65" />
        )}
        {remaining >= 1 && (
          <div className="absolute inset-x-3 top-2 bottom-1.5 rounded-[28px] border border-[#EAE3D5] bg-white/85" />
        )}

        <div
          onClick={() => {
            if (!revealed) {
              setRevealed(true);
              speakCurrent();
            }
          }}
          className={`preserve-3d relative min-h-[380px] w-full cursor-pointer transition-transform duration-500 ${
            revealed ? 'rotate-y-180' : ''
          }`}
        >
          {/* Front */}
          <div className="backface-hidden absolute inset-0 flex flex-col items-center justify-center rounded-[28px] border border-[#EAE3D5] bg-white p-8 text-center shadow-lg">
            {current.vocab ? (
              <>
                <span className="rounded-full bg-[#14213D]/10 px-3 py-1 text-xs font-bold text-[#14213D]">
                  {current.vocab.jlpt_level} • {current.vocab.topic}
                </span>
                <div className="mt-6 font-jp text-5xl font-black text-[#14213D]">
                  {current.vocab.word}
                </div>
                {showFurigana && current.vocab.reading !== current.vocab.word && (
                  <div className="mt-2 font-jp text-xl font-bold text-[#D94E41]">
                    {current.vocab.reading}
                  </div>
                )}
                {showRomaji && (
                  <div className="mt-1 text-sm font-medium text-[#647084]">{current.vocab.romaji}</div>
                )}
              </>
            ) : (
              <>
                <span className="rounded-full bg-[#D94E41]/12 px-3 py-1 text-xs font-bold text-[#D94E41]">
                  {current.kanji!.topic ?? `Kanji ${current.kanji!.jlpt_level}`} • {current.kanji!.stroke_count} nét
                </span>
                <div className="mt-6 font-jp text-8xl font-black text-[#14213D]">
                  {current.kanji!.character}
                </div>
              </>
            )}

            <div className="mt-6 flex items-center gap-2" onClick={(e) => e.stopPropagation()}>
              <button
                onClick={() => speakCurrent()}
                className="cursor-pointer rounded-full bg-[#14213D]/10 p-3 text-[#14213D] hover:bg-[#14213D]/18"
              >
                <Volume2 className="h-5 w-5" />
              </button>
              <button
                onClick={() => {
                  const next = !slowSpeech;
                  setSlowSpeech(next);
                  speakCurrent(current, next);
                }}
                className="inline-flex cursor-pointer items-center gap-1 rounded-full border border-[#EAE3D5] bg-[#F6F3EC] px-3 py-1.5 text-xs font-bold text-[#14213D]"
              >
                <Gauge className="h-3.5 w-3.5" />
                {slowSpeech ? 'Chậm' : 'Tự nhiên'}
              </button>
            </div>

            <div className="mt-6 text-xs font-semibold text-[#647084]">Chạm vào thẻ để lật đáp án</div>
          </div>

          {/* Back */}
          <div className="backface-hidden rotate-y-180 absolute inset-0 flex flex-col justify-center overflow-y-auto rounded-[28px] border border-[#EAE3D5] bg-white p-7 shadow-lg">
            {current.vocab ? (
              <div className="space-y-4">
                <div className="text-center">
                  <div className="font-jp text-3xl font-black text-[#14213D]">{current.vocab.word}</div>
                  {current.vocab.reading !== current.vocab.word && (
                    <div className="font-jp text-sm text-[#647084]">{current.vocab.reading}</div>
                  )}
                  <div className="mt-3 text-2xl font-black text-[#D94E41]">{current.vocab.meaning_vi}</div>
                  <span className="mt-1 inline-block rounded-full bg-[#14213D]/10 px-3 py-0.5 text-xs font-bold text-[#14213D]">
                    {current.vocab.part_of_speech}
                  </span>
                </div>

                {current.vocab.example_ja && (
                  <div
                    onClick={(e) => e.stopPropagation()}
                    className="rounded-2xl border-l-4 border-[#D94E41] bg-[#14213D]/5 p-4"
                  >
                    <div className="flex items-center justify-between gap-2">
                      <span className="font-jp text-base font-bold text-[#14213D]">
                        {current.vocab.example_ja}
                      </span>
                      <button
                        onClick={() => speakJapanese(current.vocab!.example_ja!, slowSpeech ? 0.65 : 0.95)}
                        className="cursor-pointer rounded-lg p-1.5 text-[#14213D] hover:bg-[#14213D]/10"
                      >
                        <Volume2 className="h-4 w-4" />
                      </button>
                    </div>
                    {showFurigana && current.vocab.example_furigana && (
                      <div className="font-jp text-xs text-[#647084]">{current.vocab.example_furigana}</div>
                    )}
                    {current.vocab.example_vi && (
                      <div className="mt-1 text-sm font-medium text-[#14213D]">
                        {current.vocab.example_vi}
                      </div>
                    )}
                  </div>
                )}
              </div>
            ) : (
              <div className="space-y-3">
                <div className="text-center">
                  <div className="font-jp text-5xl font-black text-[#14213D]">
                    {current.kanji!.character}
                  </div>
                  <div className="mt-2 text-2xl font-black text-[#D94E41]">
                    {current.kanji!.han_viet} — {current.kanji!.meaning_vi}
                  </div>
                </div>
                <div className="rounded-2xl bg-[#F6F3EC] p-3.5 text-sm">
                  {current.kanji!.on_yomi.length > 0 && (
                    <div>• Âm On: {current.kanji!.on_yomi.join('、 ')}</div>
                  )}
                  {current.kanji!.kun_yomi.length > 0 && (
                    <div>• Âm Kun: {current.kanji!.kun_yomi.join('、 ')}</div>
                  )}
                </div>
                {current.kanji!.mnemonic_vi && (
                  <div className="rounded-2xl bg-[#E09F3E]/12 p-3 text-sm text-[#14213D]">
                    Mẹo nhớ: {current.kanji!.mnemonic_vi}
                  </div>
                )}
              </div>
            )}
          </div>
        </div>
      </div>

      {/* Controls */}
      {!revealed ? (
        <button
          onClick={() => {
            setRevealed(true);
            speakCurrent();
          }}
          className="inline-flex w-full cursor-pointer items-center justify-center gap-2 rounded-2xl bg-[#14213D] py-3.5 text-sm font-extrabold text-white shadow-md"
        >
          <RotateCw className="h-4 w-4" /> Lật thẻ xem đáp án
        </button>
      ) : (
        <div className="grid grid-cols-4 gap-2.5">
          {SRS_RATINGS.map((r) => (
            <button
              key={r.value}
              onClick={() => handleRate(r.value)}
              className={`flex cursor-pointer flex-col items-center rounded-2xl border py-3 transition active:scale-95 ${r.colorClass}`}
            >
              <span className="text-sm font-extrabold">{r.label}</span>
              <span className="text-[11px] font-semibold">
                {previewIntervalLabel(current.scheduleState as SrsScheduleState, r.value)}
              </span>
            </button>
          ))}
        </div>
      )}
    </div>
  );
};

const TopicPreviewModal: React.FC<{
  type: 'vocab' | 'kanji';
  topic: string;
  vocabs: VocabItem[];
  kanjis: KanjiItem[];
  onClose: () => void;
  onStartSrs: () => void;
}> = ({ type, topic, vocabs, kanjis, onClose, onStartSrs }) => {
  const [idx, setIdx] = useState(0);
  const total = type === 'vocab' ? vocabs.length : kanjis.length;
  const vocab = type === 'vocab' ? vocabs[idx] : null;
  const kanji = type === 'kanji' ? kanjis[idx] : null;

  useEffect(() => {
    if (vocab) {
      speakJapanese(vocab.reading, 0.78);
    } else if (kanji) {
      speakJapanese(kanji.examples[0]?.word ?? kanji.character, 0.78);
    }
  }, [idx, vocab, kanji]);

  if (total === 0) return null;

  return (
    <div className="fixed inset-0 z-50 flex items-center justify-center bg-[#14213D]/55 p-4 backdrop-blur-xs">
      <div className="w-full max-w-lg rounded-[28px] border border-[#EAE3D5] bg-[#F6F3EC] p-6 shadow-2xl">
        <div className="mb-4 flex items-center justify-between gap-3">
          <div>
            <span className="rounded-full bg-[#237A57]/12 px-2.5 py-0.5 text-[10px] font-extrabold text-[#237A57]">
              BƯỚC 1 • LÀM QUEN KHÔNG CHẤM ĐIỂM
            </span>
            <h3 className="mt-1 text-lg font-black text-[#14213D]">{topic}</h3>
          </div>
          <button onClick={onClose} className="cursor-pointer rounded-xl bg-white p-2 text-[#647084]">
            <X className="h-4 w-4" />
          </button>
        </div>

        <div className="mb-3 flex items-center justify-between text-xs font-bold text-[#647084]">
          <span>
            Thẻ {idx + 1} / {total}
          </span>
          <span>Nhìn, nghe & ghi nhớ nhanh trước khi vào SRS</span>
        </div>

        <div className="h-1.5 w-full overflow-hidden rounded-full bg-[#14213D]/10">
          <div
            className="h-full rounded-full bg-[#237A57] transition-all"
            style={{ width: `${Math.round(((idx + 1) / total) * 100)}%` }}
          />
        </div>

        <div className="mt-4 rounded-3xl border border-[#EAE3D5] bg-white p-6 shadow-xs">
          {vocab && (
            <div className="space-y-3 text-center">
              <div className="font-jp text-4xl font-black text-[#14213D]">{vocab.word}</div>
              {vocab.reading !== vocab.word && (
                <div className="font-jp text-base font-semibold text-[#647084]">{vocab.reading}</div>
              )}
              <div className="text-xs font-bold text-[#647084]">{vocab.romaji}</div>
              <div className="text-xl font-black text-[#D94E41]">{vocab.meaning_vi}</div>
              <button
                onClick={() => speakJapanese(vocab.reading, 0.72)}
                className="inline-flex cursor-pointer items-center gap-1.5 rounded-full bg-[#14213D] px-4 py-1.5 text-xs font-bold text-white"
              >
                <Volume2 className="h-3.5 w-3.5" /> Nghe phát âm
              </button>
              {vocab.example_ja && (
                <div className="rounded-2xl bg-[#FAF8F3] p-3 text-left text-sm">
                  <div className="font-jp font-bold text-[#14213D]">{vocab.example_ja}</div>
                  {vocab.example_furigana && (
                    <div className="font-jp text-xs text-[#647084]">{vocab.example_furigana}</div>
                  )}
                  {vocab.example_vi && (
                    <div className="mt-0.5 text-xs font-semibold text-[#237A57]">{vocab.example_vi}</div>
                  )}
                </div>
              )}
            </div>
          )}

          {kanji && (
            <div className="space-y-3 text-center">
              <div className="font-jp text-6xl font-black text-[#14213D]">{kanji.character}</div>
              <div className="text-xl font-black text-[#D94E41]">
                {kanji.han_viet} — {kanji.meaning_vi}
              </div>
              <div className="flex flex-wrap justify-center gap-2 text-xs font-bold">
                {kanji.on_yomi.length > 0 && (
                  <span className="rounded-full bg-[#14213D]/8 px-3 py-1 text-[#14213D]">
                    On: {kanji.on_yomi.join('・')}
                  </span>
                )}
                {kanji.kun_yomi.length > 0 && (
                  <span className="rounded-full bg-[#237A57]/12 px-3 py-1 text-[#237A57]">
                    Kun: {kanji.kun_yomi.join('・')}
                  </span>
                )}
              </div>
              {kanji.mnemonic_vi && (
                <div className="rounded-2xl bg-[#E09F3E]/12 p-3 text-left text-xs font-medium text-[#14213D]">
                  Mẹo nhớ: {kanji.mnemonic_vi}
                </div>
              )}
            </div>
          )}
        </div>

        <div className="mt-4 flex items-center justify-between gap-2">
          <button
            disabled={idx === 0}
            onClick={() => setIdx((i) => Math.max(0, i - 1))}
            className="inline-flex cursor-pointer items-center gap-1 rounded-2xl border border-[#EAE3D5] bg-white px-4 py-2.5 text-xs font-bold text-[#14213D] disabled:opacity-40"
          >
            <ChevronLeft className="h-4 w-4" /> Trước
          </button>

          {idx + 1 < total ? (
            <button
              onClick={() => setIdx((i) => Math.min(total - 1, i + 1))}
              className="inline-flex flex-1 cursor-pointer items-center justify-center gap-1 rounded-2xl bg-[#14213D] py-2.5 text-xs font-extrabold text-white"
            >
              Từ tiếp theo <ChevronRight className="h-4 w-4" />
            </button>
          ) : (
            <button
              onClick={onStartSrs}
              className="inline-flex flex-1 cursor-pointer items-center justify-center gap-1.5 rounded-2xl bg-[#D94E41] py-2.5 text-xs font-extrabold text-white shadow-md"
            >
              <Play className="h-3.5 w-3.5 fill-current" /> Bắt đầu ôn SRS ngay
            </button>
          )}
        </div>
      </div>
    </div>
  );
};
