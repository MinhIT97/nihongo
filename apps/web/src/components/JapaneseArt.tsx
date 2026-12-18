import React from 'react';
import { Check } from 'lucide-react';
import { formatLocalDate } from '../lib/store';

export const HankoStamp: React.FC<{
  text: string;
  color?: string;
  size?: number;
}> = ({ text, color = '#D94E41', size = 40 }) => (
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
      className="flex h-full w-full items-center justify-center rounded border text-center whitespace-pre-line"
      style={{
        borderColor: `${color}80`,
        fontSize: Math.max(9, Math.round(size * 0.3)),
      }}
    >
      {text}
    </div>
  </div>
);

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
  const today = new Date();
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

export const ActivityHeatmap12Weeks: React.FC<{ countsByDate: Record<string, number> }> = ({
  countsByDate,
}) => {
  const weeks = React.useMemo(() => {
    const end = new Date();
    const cols: Array<Array<{ key: string; count: number }>> = [];
    const totalDays = 84; // 12 weeks * 7 days
    const start = new Date(end);
    start.setDate(end.getDate() - (totalDays - 1));

    for (let w = 0; w < 12; w++) {
      const col: Array<{ key: string; count: number }> = [];
      for (let d = 0; d < 7; d++) {
        const dt = new Date(start);
        dt.setDate(start.getDate() + w * 7 + d);
        const key = formatLocalDate(dt);
        col.push({ key, count: countsByDate[key] ?? 0 });
      }
      cols.push(col);
    }
    return cols;
  }, [countsByDate]);

  const tileColor = (count: number) => {
    if (count <= 0) return 'bg-[#14213D]/6';
    if (count < 6) return 'bg-[#237A57]/30';
    if (count < 16) return 'bg-[#237A57]/65';
    return 'bg-[#237A57]';
  };

  return (
    <div className="space-y-2">
      <div className="grid grid-cols-12 gap-1.5">
        {weeks.map((col, wIdx) => (
          <div key={wIdx} className="grid gap-1.5">
            {col.map((cell) => (
              <div
                key={cell.key}
                title={`${cell.key}: ${cell.count} lượt ôn`}
                className={`aspect-square w-full rounded-[4px] ${tileColor(cell.count)}`}
              />
            ))}
          </div>
        ))}
      </div>
      <div className="flex items-center justify-between text-[10px] font-bold text-[#647084]">
        <span>12 tuần gần nhất</span>
        <div className="flex items-center gap-1">
          <span>Ít</span>
          <span className="h-2.5 w-2.5 rounded-[2px] bg-[#14213D]/6" />
          <span className="h-2.5 w-2.5 rounded-[2px] bg-[#237A57]/30" />
          <span className="h-2.5 w-2.5 rounded-[2px] bg-[#237A57]/65" />
          <span className="h-2.5 w-2.5 rounded-[2px] bg-[#237A57]" />
          <span>Nhiều</span>
        </div>
      </div>
    </div>
  );
};
