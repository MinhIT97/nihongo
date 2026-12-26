import React, { useState } from 'react';
import { Check } from 'lucide-react';
import { formatLocalDate } from '../lib/store';

export const HankoStamp: React.FC<{
  text: string;
  color?: string;
  size?: number;
}> = ({ text, color = '#D94E41', size = 40 }) => {
  const maxLineLen = Math.max(...text.split('\n').map((line) => line.length), 1);
  const ratio = maxLineLen >= 4 ? 0.22 : maxLineLen === 3 ? 0.27 : 0.31;
  return (
    <div
      className="inline-flex shrink-0 items-center justify-center rounded-lg border-2 p-0.5 font-jp font-black leading-none select-none"
      style={{
        width: size,
        height: size,
        borderColor: color,
        color,
        transform: 'rotate(-6deg)',
      }}
    >
      <div
        className="flex h-full w-full items-center justify-center overflow-hidden rounded border px-0.5 text-center whitespace-pre"
        style={{
          borderColor: `${color}80`,
          fontSize: Math.max(8, Math.round(size * ratio)),
          lineHeight: 1.1,
        }}
      >
        {text}
      </div>
    </div>
  );
};

export const DailyGoalRing: React.FC<{
  progress: number;
  centerText: string;
  subText: string;
  size?: number;
}> = ({ progress, centerText, subText, size = 90 }) => {
  const clamped = Math.min(1, Math.max(0, progress));
  const strokeWidth = 7;
  const r = (size - strokeWidth) / 2 - 2;
  const circ = 2 * Math.PI * r;
  const offset = circ * (1 - clamped);

  return (
    <div className="relative inline-flex shrink-0 items-center justify-center" style={{ width: size, height: size }}>
      <svg width={size} height={size} className="-rotate-90">
        <defs>
          <linearGradient id="nfGoalGrad" x1="0%" y1="0%" x2="100%" y2="100%">
            <stop offset="0%" stopColor="#FFCA62" />
            <stop offset="100%" stopColor="#FF6E5A" />
          </linearGradient>
        </defs>
        <circle
          cx={size / 2}
          cy={size / 2}
          r={r}
          fill="none"
          stroke="rgba(255,255,255,0.16)"
          strokeWidth={strokeWidth}
        />
        <circle
          cx={size / 2}
          cy={size / 2}
          r={r}
          fill="none"
          stroke="url(#nfGoalGrad)"
          strokeWidth={strokeWidth}
          strokeLinecap="round"
          strokeDasharray={circ}
          strokeDashoffset={offset}
          className="transition-all duration-500"
        />
      </svg>
      <div className="absolute inset-0 flex flex-col items-center justify-center text-white">
        <span className="text-lg font-extrabold leading-none">{centerText}</span>
        <span className="mt-0.5 text-[10px] font-semibold text-white/75">{subText}</span>
      </div>
    </div>
  );
};

export const WeeklyStreakStrip: React.FC<{ countsByDate: Record<string, number> }> = ({
  countsByDate,
}) => {
  const [today] = useState(() => new Date());
  const labels = ['CN', 'T2', 'T3', 'T4', 'T5', 'T6', 'T7'];
  const days = Array.from({ length: 7 }, (_, i) => {
    const dt = new Date(today);
    dt.setDate(today.getDate() - (6 - i));
    return dt;
  });

  return (
    <div className="grid grid-cols-7 gap-2">
      {days.map((dt) => {
        const key = formatLocalDate(dt);
        const count = countsByDate[key] ?? 0;
        const active = count > 0;
        const isToday =
          dt.getDate() === today.getDate() &&
          dt.getMonth() === today.getMonth() &&
          dt.getFullYear() === today.getFullYear();

        return (
          <div key={key} className="flex flex-col items-center gap-1.5">
            <span
              className={`text-[11px] font-bold ${
                isToday ? 'text-[#D94E41]' : 'text-[#647084]'
              }`}
            >
              {labels[dt.getDay()]}
            </span>
            <div
              title={`${key}: ${count} lượt ôn`}
              className={`flex h-9 w-9 items-center justify-center rounded-full text-xs font-bold transition ${
                active
                  ? 'bg-[#D94E41] text-white shadow-sm shadow-[#D94E41]/30'
                  : isToday
                    ? 'border-2 border-[#D94E41]/60 bg-[#14213D]/5 text-[#D94E41]'
                    : 'bg-[#14213D]/5 text-[#647084]'
              }`}
            >
              {active ? <Check className="h-4 w-4 stroke-[3]" /> : dt.getDate()}
            </div>
          </div>
        );
      })}
    </div>
  );
};
