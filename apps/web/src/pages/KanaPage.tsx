import React, { useEffect, useMemo, useRef, useState } from 'react';
import { ChevronLeft, ChevronRight, Eraser, Eye, EyeOff, HelpCircle, RotateCcw, Undo2, Volume2, X } from 'lucide-react';
import { HankoStamp } from '../components/JapaneseArt';
import { useApp } from '../context/appContextDef';
import { speakJapanese } from '../lib/tts';
import type { KanaItem } from '../types/japanese';

export const KanaPage: React.FC = () => {
  const { content, settings } = useApp();
  const [kanaType, setKanaType] = useState<'hiragana' | 'katakana'>('hiragana');
  const [category, setCategory] = useState<'seion' | 'dakuon' | 'handakuon' | 'yoon'>('seion');
  const [selectedIndex, setSelectedIndex] = useState<number | null>(null);
  const [quizOpen, setQuizOpen] = useState(false);

  const filtered = useMemo(
    () => content.kanas.filter((k) => k.type === kanaType && k.category === category),
    [content.kanas, kanaType, category]
  );

  const allOfType = useMemo(
    () => content.kanas.filter((k) => k.type === kanaType),
    [content.kanas, kanaType]
  );

  return (
    <div className="space-y-5">
      <div className="flex flex-wrap items-center justify-between gap-3">
        <div>
          <h1 className="text-2xl font-black text-[#14213D]">Kana Studio</h1>
          <p className="text-sm text-[#647084]">Chạm vào từng chữ để nghe phát âm, xem mẹo nhớ và tập viết trên bảng nét.</p>
        </div>
        <button
          onClick={() => setQuizOpen(true)}
          className="inline-flex cursor-pointer items-center gap-2 rounded-2xl bg-[#14213D]/8 px-4 py-2.5 text-sm font-bold text-[#14213D] transition hover:bg-[#14213D]/15"
        >
          <HelpCircle className="h-4 w-4" />
          Quiz {kanaType === 'hiragana' ? 'Hiragana' : 'Katakana'}
        </button>
      </div>

      {/* Controls */}
      <div className="flex flex-col gap-3 sm:flex-row sm:items-center sm:justify-between">
        <div className="inline-flex rounded-2xl border border-[#EAE3D5] bg-white p-1 shadow-xs">
          {(['hiragana', 'katakana'] as const).map((t) => (
            <button
              key={t}
              onClick={() => {
                setKanaType(t);
                setSelectedIndex(null);
              }}
              className={`cursor-pointer rounded-xl px-5 py-2 text-sm font-bold transition ${
                kanaType === t ? 'bg-[#14213D] text-white' : 'text-[#647084] hover:text-[#14213D]'
              }`}
            >
              {t === 'hiragana' ? 'Hiragana あ' : 'Katakana ア'}
            </button>
          ))}
        </div>

        <div className="flex flex-wrap gap-2">
          {[
            { id: 'seion', label: 'Cơ bản (Seion)' },
            { id: 'dakuon', label: 'Âm đục (Dakuon)' },
            { id: 'handakuon', label: 'Âm bán đục' },
            { id: 'yoon', label: 'Âm ghép (Yoon)' },
          ].map((c) => (
            <button
              key={c.id}
              onClick={() => {
                setCategory(c.id as typeof category);
                setSelectedIndex(null);
              }}
              className={`cursor-pointer rounded-xl border px-3.5 py-2 text-xs font-bold transition ${
                category === c.id
                  ? 'border-[#14213D] bg-[#14213D] text-white'
                  : 'border-[#EAE3D5] bg-white text-[#647084] hover:border-[#14213D]/40'
              }`}
            >
              {c.label}
            </button>
          ))}
        </div>
      </div>

      {/* 5-column Japanese Gojuon Grid */}
      <div className="grid grid-cols-5 gap-2.5 sm:gap-3.5 md:grid-cols-6 lg:grid-cols-8">
        {filtered.map((item, idx) => (
          <button
            key={item.id}
            onClick={() => {
              speakJapanese(item.char);
              setSelectedIndex(idx);
            }}
            className="flex cursor-pointer flex-col items-center justify-center rounded-2xl border border-[#EAE3D5] bg-white py-4 shadow-xs transition hover:-translate-y-0.5 hover:border-[#D94E41]/50 hover:shadow-md active:scale-95"
          >
            <span
              className={`font-jp font-extrabold text-[#14213D] ${
                item.char.length > 1 ? 'text-xl sm:text-2xl' : 'text-3xl'
              }`}
            >
              {item.char}
            </span>
            {settings.showRomaji && (
              <span className="mt-1 text-xs font-extrabold text-[#D94E41]">{item.romaji}</span>
            )}
          </button>
        ))}
      </div>

      {/* Interactive Detail + Writing Canvas Modal */}
      {selectedIndex !== null && filtered[selectedIndex] && (
        <KanaPracticeModal
          key={selectedIndex}
          items={filtered}
          index={selectedIndex}
          onChangeIndex={setSelectedIndex}
          onClose={() => setSelectedIndex(null)}
        />
      )}

      {/* Mini Kana Quiz Modal */}
      {quizOpen && <KanaQuizModal items={allOfType} onClose={() => setQuizOpen(false)} />}
    </div>
  );
};

const KanaPracticeModal: React.FC<{
  items: KanaItem[];
  index: number;
  onChangeIndex: (i: number) => void;
  onClose: () => void;
}> = ({ items, index, onChangeIndex, onClose }) => {
  const item = items[index];
  const canvasRef = useRef<HTMLCanvasElement | null>(null);
  const [strokes, setStrokes] = useState<Array<Array<{ x: number; y: number }>>>([]);
  const [currentStroke, setCurrentStroke] = useState<Array<{ x: number; y: number }>>([]);
  const [drawing, setDrawing] = useState(false);
  const [showGuide, setShowGuide] = useState(true);
  const [inkColor, setInkColor] = useState('#14213D');
  const [strokeWidth, setStrokeWidth] = useState(12);

  useEffect(() => {
    const canvas = canvasRef.current;
    if (!canvas) return;
    const ctx = canvas.getContext('2d');
    if (!ctx) return;
    const w = canvas.width;
    const h = canvas.height;
    ctx.clearRect(0, 0, w, h);

    // Genkouyoushi dashed crosshairs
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

    // Draw strokes
    ctx.save();
    ctx.strokeStyle = inkColor;
    ctx.lineWidth = strokeWidth;
    ctx.lineCap = 'round';
    ctx.lineJoin = 'round';

    for (const stroke of [...strokes, currentStroke]) {
      if (stroke.length === 0) continue;
      if (stroke.length === 1) {
        ctx.fillStyle = inkColor;
        ctx.beginPath();
        ctx.arc(stroke[0].x, stroke[0].y, strokeWidth / 2, 0, Math.PI * 2);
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
  }, [strokes, currentStroke, inkColor, strokeWidth]);

  const getPoint = (e: React.PointerEvent<HTMLCanvasElement>) => {
    const rect = e.currentTarget.getBoundingClientRect();
    const scaleX = e.currentTarget.width / rect.width;
    const scaleY = e.currentTarget.height / rect.height;
    return {
      x: (e.clientX - rect.left) * scaleX,
      y: (e.clientY - rect.top) * scaleY,
    };
  };

  return (
    <div className="fixed inset-0 z-50 flex items-center justify-center bg-[#14213D]/55 p-4 backdrop-blur-xs">
      <div className="w-full max-w-xl rounded-[28px] border border-[#EAE3D5] bg-[#F6F3EC] p-5 shadow-2xl md:p-6">
        <div className="mb-4 flex items-center justify-between">
          <div className="flex items-center gap-3">
            <div className="flex h-14 w-14 items-center justify-center rounded-2xl bg-[#14213D] font-jp text-3xl font-black text-white">
              {item.char}
            </div>
            <div>
              <div className="flex items-center gap-2">
                <span className="text-xl font-black text-[#14213D]">{item.romaji.toUpperCase()}</span>
                <span className="rounded-full bg-[#D94E41]/12 px-2.5 py-0.5 text-xs font-bold text-[#D94E41]">
                  {item.stroke_count} nét
                </span>
              </div>
              {item.mnemonic && <p className="mt-0.5 text-xs text-[#647084]">{item.mnemonic}</p>}
            </div>
          </div>
          <div className="flex items-center gap-1.5">
            <button
              onClick={() => speakJapanese(item.char)}
              className="cursor-pointer rounded-xl bg-white p-2.5 text-[#14213D] shadow-xs hover:bg-[#14213D]/10"
              title="Nghe phát âm"
            >
              <Volume2 className="h-5 w-5" />
            </button>
            <button
              onClick={onClose}
              className="cursor-pointer rounded-xl bg-white p-2.5 text-[#647084] shadow-xs hover:text-[#14213D]"
            >
              <X className="h-5 w-5" />
            </button>
          </div>
        </div>

        {/* Ink & guide bar */}
        <div className="mb-3 flex flex-wrap items-center justify-between gap-2">
          <div className="flex items-center gap-2">
            <span className="text-xs font-bold text-[#647084]">Mực bút:</span>
            {['#14213D', '#1A1A1A', '#D94E41'].map((c) => (
              <button
                key={c}
                onClick={() => setInkColor(c)}
                className={`h-6 w-6 cursor-pointer rounded-full border-2 transition ${
                  inkColor === c ? 'scale-110 border-[#E09F3E]' : 'border-white'
                }`}
                style={{ backgroundColor: c }}
              />
            ))}
            <button
              onClick={() => setStrokeWidth((w) => (w > 10 ? 7 : 12))}
              className="ml-2 cursor-pointer rounded-lg border border-[#EAE3D5] bg-white px-2.5 py-1 text-xs font-bold text-[#14213D]"
            >
              {strokeWidth > 10 ? 'Nét đậm' : 'Nét mảnh'}
            </button>
          </div>

          <button
            onClick={() => setShowGuide((g) => !g)}
            className="inline-flex cursor-pointer items-center gap-1 rounded-lg border border-[#EAE3D5] bg-white px-2.5 py-1 text-xs font-bold text-[#14213D]"
          >
            {showGuide ? <Eye className="h-3.5 w-3.5" /> : <EyeOff className="h-3.5 w-3.5" />}
            {showGuide ? 'Ẩn chữ mẫu' : 'Hiện chữ mẫu'}
          </button>
        </div>

        {/* Genkouyoushi Canvas */}
        <div className="relative mx-auto aspect-square max-h-[340px] w-full max-w-[340px] overflow-hidden rounded-[24px] border-2 border-[#D94E41]/35 bg-[#FFFDF8] shadow-inner">
          {showGuide && (
            <div className="pointer-events-none absolute inset-0 flex items-center justify-center font-jp text-[200px] leading-none text-gray-300/45 select-none">
              {item.char}
            </div>
          )}
          <div className="pointer-events-none absolute right-3 bottom-3 opacity-55">
            <HankoStamp text="書道" size={32} />
          </div>
          <canvas
            ref={canvasRef}
            width={340}
            height={340}
            className="relative z-10 h-full w-full touch-none cursor-crosshair"
            onPointerDown={(e) => {
              e.currentTarget.setPointerCapture(e.pointerId);
              setDrawing(true);
              setCurrentStroke([getPoint(e)]);
            }}
            onPointerMove={(e) => {
              if (!drawing) return;
              const pt = getPoint(e);
              setCurrentStroke((prev) => [...prev, pt]);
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

        {item.example_word && (
          <div className="mt-3 flex items-center justify-between rounded-2xl border border-[#EAE3D5] bg-white px-4 py-2.5">
            <div className="text-sm">
              <span className="font-jp font-extrabold text-[#14213D]">{item.example_word}</span>
              <span className="mx-2 text-[#647084]">—</span>
              <span className="font-semibold text-[#647084]">{item.example_meaning}</span>
            </div>
            <button
              onClick={() => speakJapanese(item.example_word!)}
              className="cursor-pointer rounded-lg p-1.5 text-[#14213D] hover:bg-[#14213D]/10"
            >
              <Volume2 className="h-4 w-4" />
            </button>
          </div>
        )}

        {/* Toolbar */}
        <div className="mt-4 flex items-center justify-between rounded-2xl border border-[#EAE3D5] bg-white px-3 py-2">
          <div className="flex gap-1.5">
            <button
              disabled={strokes.length === 0}
              onClick={() => setStrokes((s) => s.slice(0, -1))}
              className="inline-flex cursor-pointer items-center gap-1 rounded-xl border border-[#EAE3D5] px-3 py-1.5 text-xs font-bold disabled:opacity-40"
            >
              <Undo2 className="h-3.5 w-3.5" /> Hoàn tác
            </button>
            <button
              disabled={strokes.length === 0}
              onClick={() => setStrokes([])}
              className="inline-flex cursor-pointer items-center gap-1 rounded-xl border border-[#EAE3D5] px-3 py-1.5 text-xs font-bold disabled:opacity-40"
            >
              <Eraser className="h-3.5 w-3.5" /> Xóa
            </button>
          </div>

          <div className="flex items-center gap-2">
            <button
              disabled={index <= 0}
              onClick={() => {
                const next = index - 1;
                onChangeIndex(next);
                speakJapanese(items[next].char);
              }}
              className="cursor-pointer rounded-xl bg-[#14213D]/10 p-2 text-[#14213D] disabled:opacity-35"
            >
              <ChevronLeft className="h-4 w-4" />
            </button>
            <span className="text-xs font-extrabold text-[#14213D]">
              {index + 1} / {items.length}
            </span>
            <button
              disabled={index >= items.length - 1}
              onClick={() => {
                const next = index + 1;
                onChangeIndex(next);
                speakJapanese(items[next].char);
              }}
              className="cursor-pointer rounded-xl bg-[#14213D] p-2 text-white disabled:opacity-35"
            >
              <ChevronRight className="h-4 w-4" />
            </button>
          </div>
        </div>
      </div>
    </div>
  );
};

function seededShuffle<T>(input: readonly T[], seedValue: number): T[] {
  const arr = [...input];
  let s = seedValue >>> 0;
  for (let i = arr.length - 1; i > 0; i--) {
    s = (s + 0x6d2b79f5) >>> 0;
    let t = Math.imul(s ^ (s >>> 15), 1 | s);
    t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
    const rand = ((t ^ (t >>> 14)) >>> 0) / 4294967296;
    const j = Math.floor(rand * (i + 1));
    [arr[i], arr[j]] = [arr[j], arr[i]];
  }
  return arr;
}

function hashString(str: string): number {
  let h = 2166136261;
  for (let i = 0; i < str.length; i++) {
    h ^= str.charCodeAt(i);
    h = Math.imul(h, 16777619);
  }
  return h >>> 0;
}

const KanaQuizModal: React.FC<{ items: KanaItem[]; onClose: () => void }> = ({ items, onClose }) => {
  const [seed, setSeed] = useState(1);
  const questions = useMemo(() => {
    return seededShuffle(items, seed * 2654435761 + items.length).slice(0, Math.min(10, items.length));
  }, [items, seed]);

  const [idx, setIdx] = useState(0);
  const [score, setScore] = useState(0);
  const [picked, setPicked] = useState<string | null>(null);

  const current = questions[idx];
  const options = useMemo(() => {
    if (!current) return [];
    const baseSeed = hashString(current.romaji) ^ (seed * 2654435761);
    const distractors = seededShuffle(
      Array.from(new Set(items.filter((i) => i.romaji !== current.romaji).map((i) => i.romaji))),
      baseSeed
    ).slice(0, 3);
    return seededShuffle([current.romaji, ...distractors], baseSeed ^ 0x9e3779b9);
  }, [current, items, seed]);

  return (
    <div className="fixed inset-0 z-50 flex items-center justify-center bg-[#14213D]/55 p-4 backdrop-blur-xs">
      <div className="w-full max-w-md rounded-[28px] border border-[#EAE3D5] bg-[#F6F3EC] p-6 shadow-2xl">
        <div className="mb-4 flex items-center justify-between">
          <h3 className="text-lg font-black text-[#14213D]">Kiểm tra Kana</h3>
          <button onClick={onClose} className="cursor-pointer rounded-xl bg-white p-2 text-[#647084]">
            <X className="h-4 w-4" />
          </button>
        </div>

        {idx >= questions.length ? (
          <div className="rounded-3xl border border-[#EAE3D5] bg-white p-8 text-center">
            <div className="mb-3 flex justify-center">
              <HankoStamp text="合格" size={56} color="#237A57" />
            </div>
            <div className="text-xl font-black text-[#14213D]">
              Điểm số: {score} / {questions.length}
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
              <RotateCcw className="h-4 w-4" /> Làm lại lượt mới
            </button>
          </div>
        ) : (
          <div className="space-y-4">
            <div className="rounded-3xl border border-[#EAE3D5] bg-white py-8 text-center shadow-xs">
              <div className="font-jp text-7xl font-black text-[#14213D]">{current.char}</div>
              <button
                onClick={() => speakJapanese(current.char)}
                className="mt-3 inline-flex cursor-pointer items-center gap-1.5 rounded-full bg-[#14213D]/8 px-3 py-1.5 text-xs font-bold text-[#14213D]"
              >
                <Volume2 className="h-3.5 w-3.5" /> Nghe phát âm
              </button>
            </div>

            <div className="grid grid-cols-2 gap-2.5">
              {options.map((opt) => {
                const isCorrect = opt === current.romaji;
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
                      speakJapanese(current.char);
                    }}
                    className={`cursor-pointer rounded-2xl border-2 py-3.5 text-lg font-black transition ${cls}`}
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
                {idx + 1 === questions.length ? 'Xem kết quả' : 'Câu tiếp theo'}
              </button>
            )}
          </div>
        )}
      </div>
    </div>
  );
};
