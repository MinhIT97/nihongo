import React, { useState } from 'react';
import { Check, Lock, RefreshCw, Sparkles, X } from 'lucide-react';
import { useApp } from '../context/appContextDef';
import { JLPT_LEVELS, type JlptLevel } from '../lib/jlptLevels';

export const LevelSwitcherBadge: React.FC<{
  onClick: () => void;
  compact?: boolean;
}> = ({ onClick, compact = false }) => {
  const { activeLevel } = useApp();
  const meta = JLPT_LEVELS.find((l) => l.code === activeLevel) ?? JLPT_LEVELS[0];

  return (
    <button
      type="button"
      onClick={onClick}
      className={`inline-flex cursor-pointer items-center justify-between gap-2 rounded-2xl border border-[#EAE3D5] bg-[#FAF8F3] text-left transition hover:border-[#14213D]/35 ${
        compact ? 'px-3 py-1.5' : 'w-full px-3.5 py-2.5'
      }`}
    >
      <div className="flex items-center gap-2.5">
        <span
          className="flex h-7 w-7 shrink-0 items-center justify-center rounded-xl text-[11px] font-black text-white"
          style={{ backgroundColor: meta.accentHex }}
        >
          {meta.code}
        </span>
        {!compact && (
          <div>
            <div className="text-xs font-black text-[#14213D]">Cấp độ {meta.code}</div>
            <div className="text-[10px] font-semibold text-[#647084]">Chuyển lộ trình ▾</div>
          </div>
        )}
        {compact && <span className="text-xs font-black text-[#14213D]">JLPT {meta.code} ▾</span>}
      </div>
    </button>
  );
};

export const LevelSwitcherModal: React.FC<{
  open: boolean;
  onClose: () => void;
}> = ({ open, onClose }) => {
  const { activeLevel, setActiveLevel, levelStats, refreshContentFromServer } = useApp();
  const [syncingPack, setSyncingPack] = useState(false);
  const [packMsg, setPackMsg] = useState<string | null>(null);

  if (!open) return null;

  const pickLevel = (code: JlptLevel) => {
    setActiveLevel(code);
    setPackMsg(null);
    onClose();
  };

  const handleRefreshPacks = async () => {
    setSyncingPack(true);
    setPackMsg(null);
    try {
      const msg = await refreshContentFromServer();
      setPackMsg(msg);
    } catch {
      setPackMsg('Không thể tải gói mới từ máy chủ lúc này. Bạn vẫn học offline bình thường.');
    } finally {
      setSyncingPack(false);
    }
  };

  return (
    <div className="fixed inset-0 z-50 flex items-center justify-center bg-[#14213D]/55 p-4 backdrop-blur-xs">
      <div className="w-full max-w-lg rounded-[28px] border border-[#EAE3D5] bg-[#F6F3EC] p-6 shadow-2xl">
        <div className="mb-4 flex items-center justify-between">
          <div>
            <h3 className="text-lg font-black text-[#14213D]">Chọn cấp độ JLPT</h3>
            <p className="text-xs font-medium text-[#647084]">
              Kiến trúc đa cấp độ: chuyển mượt từ N5 lên N1 khi bổ sung gói bài học.
            </p>
          </div>
          <button
            type="button"
            onClick={onClose}
            className="cursor-pointer rounded-xl bg-white p-2 text-[#647084]"
          >
            <X className="h-4 w-4" />
          </button>
        </div>

        <div className="space-y-2.5">
          {JLPT_LEVELS.map((meta) => {
            const stats = levelStats.find((s) => s.level === meta.code);
            const isSelected = activeLevel === meta.code;
            const isReady = Boolean(stats?.isReady);
            return (
              <button
                key={meta.code}
                type="button"
                onClick={() => pickLevel(meta.code)}
                className={`flex w-full cursor-pointer items-center justify-between gap-3 rounded-2xl border-2 p-4 text-left transition ${
                  isSelected
                    ? 'border-[#14213D] bg-white shadow-sm'
                    : 'border-[#EAE3D5] bg-white/80 hover:border-[#14213D]/35'
                }`}
              >
                <div className="flex items-center gap-3.5">
                  <div
                    className="flex h-12 w-12 shrink-0 flex-col items-center justify-center rounded-2xl text-white"
                    style={{ backgroundColor: meta.accentHex }}
                  >
                    <span className="font-jp text-[10px] font-bold opacity-85">
                      {meta.kanjiLabel}
                    </span>
                    <span className="text-sm font-black leading-none">{meta.code}</span>
                  </div>
                  <div>
                    <div className="flex flex-wrap items-center gap-2">
                      <span className="text-sm font-black text-[#14213D]">{meta.titleVi}</span>
                      {isReady ? (
                        <span className="inline-flex items-center gap-1 rounded-full bg-[#237A57]/12 px-2 py-0.5 text-[10px] font-extrabold text-[#237A57]">
                          <Sparkles className="h-2.5 w-2.5" /> Sẵn sàng
                        </span>
                      ) : (
                        <span className="inline-flex items-center gap-1 rounded-full bg-[#14213D]/8 px-2 py-0.5 text-[10px] font-bold text-[#647084]">
                          <Lock className="h-2.5 w-2.5" /> Sắp mở
                        </span>
                      )}
                    </div>
                    <p className="mt-0.5 text-xs text-[#647084]">{meta.subtitleVi}</p>
                    {isReady && stats && (
                      <div className="mt-1 text-[11px] font-bold text-[#14213D]">
                        {stats.vocabCount} từ vựng • {stats.kanjiCount} Kanji • {stats.grammarCount} ngữ pháp • {stats.dialogueCount} Kaiwa
                      </div>
                    )}
                  </div>
                </div>

                {isSelected && (
                  <span className="flex h-7 w-7 shrink-0 items-center justify-center rounded-full bg-[#14213D] text-white">
                    <Check className="h-4 w-4" />
                  </span>
                )}
              </button>
            );
          })}
        </div>

        <div className="mt-4 flex flex-wrap items-center justify-between gap-2 border-t border-[#EAE3D5] pt-3">
          <span className="text-[11px] font-semibold text-[#647084]">
            {packMsg ?? 'Kana Studio luôn mở cho mọi cấp độ.'}
          </span>
          <button
            type="button"
            disabled={syncingPack}
            onClick={handleRefreshPacks}
            className="inline-flex cursor-pointer items-center gap-1.5 rounded-xl bg-white px-3 py-1.5 text-xs font-extrabold text-[#14213D] shadow-xs transition hover:bg-[#FAF8F3] disabled:opacity-50"
          >
            <RefreshCw className={`h-3.5 w-3.5 ${syncingPack ? 'animate-spin' : ''}`} />
            {syncingPack ? 'Đang kiểm tra...' : 'Cập nhật gói bài học'}
          </button>
        </div>
      </div>
    </div>
  );
};
