import React, { useMemo, useState } from 'react';
import { ChevronDown, HelpCircle, RotateCcw, Volume2, X } from 'lucide-react';
import { HankoStamp } from '../components/JapaneseArt';
import { useApp } from '../context/AppContext';
import { speakJapanese } from '../lib/tts';

export const GrammarQuizPage: React.FC<{
  initialQuizOpen?: boolean;
  onClearQuizOpen?: () => void;
}> = ({ initialQuizOpen = false, onClearQuizOpen }) => {
  const { content, settings } = useApp();
  const [expandedId, setExpandedId] = useState<string | null>(content.grammars[0]?.id ?? null);
  const [quizOpen, setQuizOpen] = useState(initialQuizOpen);

  return (
    <div className="space-y-5">
      <div className="flex flex-wrap items-center justify-between gap-3">
        <div>
          <h1 className="text-2xl font-black text-[#14213D]">Ngữ pháp & Quiz N5</h1>
          <p className="text-sm text-[#647084]">Cấu trúc câu nền tảng JLPT N5 kèm ví dụ song ngữ và bài kiểm tra nhanh.</p>
        </div>
        <button
          onClick={() => setQuizOpen(true)}
          className="inline-flex cursor-pointer items-center gap-2 rounded-2xl bg-[#D94E41] px-5 py-3 text-sm font-extrabold text-white shadow-lg shadow-[#D94E41]/25 transition hover:brightness-110"
        >
          <HelpCircle className="h-4 w-4" /> Làm Quiz Từ vựng N5
        </button>
      </div>

      <div className="space-y-3">
        {content.grammars.map((g, i) => {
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
                    <div className="font-jp text-base font-black text-[#14213D] md:text-lg">{g.pattern}</div>
                    <div className="text-xs font-medium text-[#647084]">
                      Bài {g.lesson_number} • {g.title_vi}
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

      {quizOpen && (
        <VocabQuizModal
          onClose={() => {
            setQuizOpen(false);
            onClearQuizOpen?.();
          }}
        />
      )}
    </div>
  );
};

const VocabQuizModal: React.FC<{ onClose: () => void }> = ({ onClose }) => {
  const { content } = useApp();
  const [seed, setSeed] = useState(0);

  const questions = useMemo(() => {
    void seed;
    return [...content.vocabularies]
      .sort(() => Math.random() - 0.5)
      .slice(0, Math.min(10, content.vocabularies.length));
  }, [content.vocabularies, seed]);

  const [idx, setIdx] = useState(0);
  const [score, setScore] = useState(0);
  const [picked, setPicked] = useState<string | null>(null);

  const current = questions[idx];
  const options = useMemo(() => {
    if (!current) return [];
    const distractors = Array.from(
      new Set(content.vocabularies.filter((v) => v.id !== current.id).map((v) => v.meaning_vi))
    )
      .sort(() => Math.random() - 0.5)
      .slice(0, 3);
    return [current.meaning_vi, ...distractors].sort(() => Math.random() - 0.5);
  }, [current, content.vocabularies]);

  return (
    <div className="fixed inset-0 z-50 flex items-center justify-center bg-[#14213D]/55 p-4 backdrop-blur-xs">
      <div className="w-full max-w-md rounded-[28px] border border-[#EAE3D5] bg-[#F6F3EC] p-6 shadow-2xl">
        <div className="mb-4 flex items-center justify-between">
          <h3 className="text-lg font-black text-[#14213D]">Trắc nghiệm Từ vựng N5</h3>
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
            <button
              onClick={() => {
                setSeed((s) => s + 1);
                setIdx(0);
                setScore(0);
                setPicked(null);
              }}
              className="mt-5 inline-flex cursor-pointer items-center gap-2 rounded-2xl bg-[#D94E41] px-5 py-3 text-sm font-extrabold text-white"
            >
              <RotateCcw className="h-4 w-4" /> Thi lượt mới
            </button>
          </div>
        ) : (
          <div className="space-y-4">
            <div className="flex justify-between text-xs font-bold text-[#647084]">
              <span>Câu {idx + 1} / {questions.length}</span>
              <span>Điểm: {score}</span>
            </div>

            <div className="rounded-3xl border border-[#EAE3D5] bg-white p-6 text-center shadow-xs">
              <div className="font-jp text-4xl font-black text-[#14213D]">{current.word}</div>
              <div className="mt-1 font-jp text-sm text-[#647084]">{current.reading}</div>
              <button
                onClick={() => speakJapanese(current.reading)}
                className="mt-3 inline-flex cursor-pointer items-center gap-1.5 rounded-full bg-[#14213D]/8 px-3 py-1.5 text-xs font-bold text-[#14213D]"
              >
                <Volume2 className="h-3.5 w-3.5" /> Nghe
              </button>
            </div>

            <div className="space-y-2">
              {options.map((opt) => {
                const isCorrect = opt === current.meaning_vi;
                const isSelected = picked === opt;
                let cls = 'border-[#EAE3D5] bg-white text-[#14213D] hover:border-[#14213D]/40';
                if (picked) {
                  if (isCorrect) cls = 'border-[#237A57] bg-[#237A57]/15 text-[#237A57]';
                  else if (isSelected) cls = 'border-[#D94E41] bg-[#D94E41]/15 text-[#D94E41]';
                }
                return (
                  <button
                    key={opt}
                    onClick={() => {
                      if (picked) return;
                      setPicked(opt);
                      if (isCorrect) setScore((s) => s + 1);
                      speakJapanese(current.reading);
                    }}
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
