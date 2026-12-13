import React, { useMemo, useState } from 'react';
import { CloudUpload, Gauge, Lightbulb, RotateCw, Search, Volume2, X } from 'lucide-react';
import { HankoStamp } from '../components/JapaneseArt';
import { useApp } from '../context/AppContext';
import { previewIntervalLabel, SRS_RATINGS, type SrsRating, type SrsScheduleState } from '../lib/fsrs';
import { buildStudyQueue, recordCardReview } from '../lib/store';
import { speakJapanese } from '../lib/tts';
import type { KanjiItem } from '../types/japanese';

export const StudyPage: React.FC<{
  initialSessionType?: 'vocab' | 'kanji' | null;
  onClearInitialSession?: () => void;
}> = ({ initialSessionType, onClearInitialSession }) => {
  const { content, settings, summary, refreshSummary, syncNow } = useApp();
  const [mode, setMode] = useState<'vocab' | 'kanji'>(initialSessionType ?? 'vocab');
  const [search, setSearch] = useState('');
  const [lesson, setLesson] = useState<number | null>(null);
  const [expandedVocabId, setExpandedVocabId] = useState<string | null>(null);
  const [activeKanji, setActiveKanji] = useState<KanjiItem | null>(null);
  const [sessionType, setSessionType] = useState<'vocab' | 'kanji' | null>(initialSessionType ?? null);

  const filteredVocabs = useMemo(() => {
    const q = search.trim().toLowerCase();
    return content.vocabularies.filter((v) => {
      if (lesson !== null && v.lesson_number !== lesson) return false;
      if (!q) return true;
      return (
        v.word.toLowerCase().includes(q) ||
        v.reading.toLowerCase().includes(q) ||
        v.romaji.toLowerCase().includes(q) ||
        v.meaning_vi.toLowerCase().includes(q)
      );
    });
  }, [content.vocabularies, lesson, search]);

  const filteredKanjis = useMemo(() => {
    const q = search.trim().toLowerCase();
    return content.kanjis.filter((k) => {
      if (!q) return true;
      return (
        k.character.includes(q) ||
        k.han_viet.toLowerCase().includes(q) ||
        k.meaning_vi.toLowerCase().includes(q)
      );
    });
  }, [content.kanjis, search]);

  if (sessionType) {
    return (
      <FlashcardSessionView
        itemType={sessionType}
        lessonNumber={sessionType === 'vocab' ? lesson : null}
        onClose={() => {
          setSessionType(null);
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
          <h1 className="text-2xl font-black text-[#14213D]">Từ vựng & Kanji N5</h1>
          <p className="text-sm text-[#647084]">Ôn tập theo thuật toán lặp lại ngắt quãng FSRS và lưu tiến độ trên mọi thiết bị.</p>
        </div>

        <button
          onClick={() => setSessionType(mode)}
          className="inline-flex cursor-pointer items-center gap-2 rounded-2xl bg-[#D94E41] px-5 py-3 text-sm font-extrabold text-white shadow-lg shadow-[#D94E41]/25 transition hover:brightness-110 active:scale-[0.98]"
        >
          <StyleIconFallback />
          {mode === 'vocab'
            ? `Học Từ vựng SRS (${summary.dueVocabCount} đến hạn)`
            : `Học Kanji SRS (${summary.dueKanjiCount} đến hạn)`}
        </button>
      </div>

      {/* Mode + Search */}
      <div className="flex flex-col gap-3 sm:flex-row sm:items-center">
        <div className="inline-flex shrink-0 rounded-2xl border border-[#EAE3D5] bg-white p-1 shadow-xs">
          {(['vocab', 'kanji'] as const).map((m) => (
            <button
              key={m}
              onClick={() => setMode(m)}
              className={`cursor-pointer rounded-xl px-5 py-2 text-sm font-bold transition ${
                mode === m ? 'bg-[#14213D] text-white' : 'text-[#647084] hover:text-[#14213D]'
              }`}
            >
              {m === 'vocab' ? 'Từ vựng N5' : 'Chữ Kanji N5'}
            </button>
          ))}
        </div>

        <div className="relative flex-1">
          <Search className="pointer-events-none absolute top-1/2 left-4 h-4 w-4 -translate-y-1/2 text-[#647084]" />
          <input
            value={search}
            onChange={(e) => setSearch(e.target.value)}
            placeholder={
              mode === 'vocab'
                ? 'Tìm từ tiếng Nhật, romaji hoặc nghĩa...'
                : 'Tìm chữ Kanji, âm Hán-Việt hoặc nghĩa...'
            }
            className="w-full rounded-2xl border border-[#EAE3D5] bg-white py-2.5 pr-4 pl-10 text-sm outline-none focus:border-[#14213D]"
          />
        </div>
      </div>

      {mode === 'vocab' && (
        <div className="flex flex-wrap gap-2">
          <button
            onClick={() => setLesson(null)}
            className={`cursor-pointer rounded-xl border px-3.5 py-1.5 text-xs font-bold transition ${
              lesson === null
                ? 'border-[#14213D] bg-[#14213D] text-white'
                : 'border-[#EAE3D5] bg-white text-[#647084]'
            }`}
          >
            Tất cả bài
          </button>
          {[1, 2, 3, 4, 5, 6].map((n) => (
            <button
              key={n}
              onClick={() => setLesson(n)}
              className={`cursor-pointer rounded-xl border px-3.5 py-1.5 text-xs font-bold transition ${
                lesson === n
                  ? 'border-[#14213D] bg-[#14213D] text-white'
                  : 'border-[#EAE3D5] bg-white text-[#647084]'
              }`}
            >
              Bài {n}
            </button>
          ))}
        </div>
      )}

      {/* List / Grid */}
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
                    <div className="mt-2 flex items-center gap-2 text-xs text-[#647084]">
                      <span className="rounded-full bg-[#14213D]/8 px-2.5 py-0.5 font-bold text-[#14213D]">
                        Bài {v.lesson_number}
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
                    <span className="rounded-full bg-[#14213D]/10 px-2.5 py-0.5 text-[#14213D]">
                      {activeKanji.jlpt_level}
                    </span>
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
            </div>
          </div>
        </div>
      )}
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
  itemType: 'vocab' | 'kanji';
  lessonNumber: number | null;
  onClose: () => void;
  onSync: () => Promise<string>;
  isLoggedIn: boolean;
  showFurigana: boolean;
  showRomaji: boolean;
  onReviewed: () => void;
}> = ({
  itemType,
  lessonNumber,
  onClose,
  onSync,
  isLoggedIn,
  showFurigana,
  showRomaji,
  onReviewed,
}) => {
  const { content } = useApp();
  const [queue] = useState(() =>
    buildStudyQueue({ content, itemType, newLimit: 10, lessonNumber })
  );
  const [index, setIndex] = useState(0);
  const [revealed, setRevealed] = useState(false);
  const [correctCount, setCorrectCount] = useState(0);
  const [slowSpeech, setSlowSpeech] = useState(true);
  const [syncMsg, setSyncMsg] = useState<string | null>(null);
  const shownAtRef = React.useRef(Date.now());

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
    const sec = Math.min(120, Math.max(2, Math.round((Date.now() - shownAtRef.current) / 1000)));
    recordCardReview({
      itemType: current.itemType,
      itemId: current.itemId,
      currentState: current.scheduleState as SrsScheduleState,
      rating,
      studySeconds: sec,
    });
    if (rating !== 1) setCorrectCount((c) => c + 1);
    onReviewed();
    setRevealed(false);
    setIndex((i) => i + 1);
    shownAtRef.current = Date.now();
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
      <div className="flex items-center justify-between">
        <button
          onClick={onClose}
          className="cursor-pointer rounded-xl border border-[#EAE3D5] bg-white px-3.5 py-2 text-xs font-bold text-[#14213D]"
        >
          ← Thoát phiên học
        </button>
        <span className="rounded-full bg-[#14213D]/10 px-3.5 py-1 text-xs font-extrabold text-[#14213D]">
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
                  Kanji {current.kanji!.jlpt_level} • {current.kanji!.stroke_count} nét
                </span>
                <div className="mt-6 font-jp text-8xl font-black text-[#14213D]">
                  {current.kanji!.character}
                </div>
              </>
            )}

            <div
              className="mt-6 flex items-center gap-2"
              onClick={(e) => e.stopPropagation()}
            >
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
