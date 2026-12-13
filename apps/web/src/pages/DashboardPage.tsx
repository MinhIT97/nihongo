import React from 'react';
import { ArrowRight, Brush, Clock, CloudUpload, Flame, Play, ShieldCheck } from 'lucide-react';
import { DailyGoalRing, HankoStamp, WeeklyStreakStrip } from '../components/JapaneseArt';
import { useApp } from '../context/AppContext';

export type NavTab = 'dashboard' | 'kana' | 'study' | 'grammar' | 'sync';

export const DashboardPage: React.FC<{
  onNavigate: (tab: NavTab) => void;
  onStartStudy: (itemType: 'vocab' | 'kanji') => void;
  onOpenQuiz: () => void;
}> = ({ onNavigate, onStartStudy, onOpenQuiz }) => {
  const { settings, summary } = useApp();
  const dueTotal = summary.dueVocabCount + summary.dueKanjiCount;
  const goalProgress = summary.todayReviews / Math.max(1, settings.dailyGoal);

  return (
    <div className="space-y-6">
      {/* Hero Japanese Card */}
      <div
        className="relative overflow-hidden rounded-[28px] bg-[#14213D] p-6 text-white shadow-xl shadow-[#14213D]/20 md:p-8"
        style={{ background: 'linear-gradient(135deg, #121E38 0%, #1F3864 100%)' }}
      >
        {/* Seigaiha pattern overlay */}
        <div className="seigaiha-bg pointer-events-none absolute inset-0" />
        {/* Decorative rising sun + Fuji silhouette */}
        <svg
          className="pointer-events-none absolute right-0 bottom-0 h-full w-72 opacity-90"
          viewBox="0 0 300 220"
          fill="none"
        >
          <circle cx="220" cy="68" r="42" fill="#D94E41" fillOpacity="0.28" />
          <path d="M90 220L178 96H206L296 220H90Z" fill="#FFFFFF" fillOpacity="0.06" />
        </svg>

        <div className="relative z-10 flex flex-col justify-between gap-6 md:flex-row md:items-center">
          <div className="space-y-4">
            <div className="flex flex-wrap items-center gap-2">
              <span className="inline-flex items-center gap-1.5 rounded-full bg-white/15 px-3 py-1 text-xs font-bold">
                <Flame className="h-3.5 w-3.5 text-[#FFCA62]" />
                {summary.streakDays} ngày streak
              </span>
              <span className="rounded-full bg-[#D94E41] px-3 py-1 text-xs font-extrabold">
                JLPT N5
              </span>
            </div>

            <div>
              <h1 className="text-2xl font-black tracking-tight md:text-3xl">
                {dueTotal > 0 ? `${dueTotal} thẻ đang chờ bạn ôn tập` : 'Sẵn sàng mở khóa bài học hôm nay'}
              </h1>
              <p className="mt-1.5 text-sm text-white/75">
                Còn <span className="font-bold text-white">{summary.newVocabAvailable}</span> từ mới N5 chưa học •{' '}
                {settings.token ? 'Đồng bộ đa nền tảng đã bật' : 'Đang lưu trên trình duyệt'}
              </p>
            </div>

            <div className="flex flex-wrap gap-3 pt-1">
              <button
                onClick={() => onStartStudy('vocab')}
                className="inline-flex cursor-pointer items-center gap-2 rounded-2xl bg-[#D94E41] px-5 py-3 text-sm font-extrabold text-white shadow-lg shadow-[#D94E41]/35 transition hover:brightness-110 active:scale-[0.98]"
              >
                <Play className="h-4 w-4 fill-current" />
                Học Từ vựng SRS
              </button>
              <button
                onClick={() => onStartStudy('kanji')}
                className="inline-flex cursor-pointer items-center gap-2 rounded-2xl border border-white/25 bg-white/15 px-5 py-3 text-sm font-extrabold text-white transition hover:bg-white/25 active:scale-[0.98]"
              >
                <Brush className="h-4 w-4" />
                Ôn Kanji
              </button>
            </div>
          </div>

          <DailyGoalRing
            progress={goalProgress}
            centerText={`${summary.todayReviews}`}
            subText={`/${settings.dailyGoal} thẻ`}
            size={104}
          />
        </div>
      </div>

      {/* Weekly Streak + 3 Metrics */}
      <div className="grid gap-4 lg:grid-cols-12">
        <div className="rounded-3xl border border-[#EAE3D5] bg-white p-5 shadow-sm lg:col-span-6">
          <div className="mb-3 flex items-center justify-between">
            <h2 className="text-sm font-extrabold text-[#14213D]">Nhịp học 7 ngày qua</h2>
            <span className="rounded-full bg-[#D94E41]/10 px-3 py-1 text-xs font-bold text-[#D94E41]">
              {summary.todayReviews} lượt hôm nay
            </span>
          </div>
          <WeeklyStreakStrip countsByDate={summary.recentDailyReviews} />
        </div>

        <div className="grid grid-cols-3 gap-3 lg:col-span-6">
          <div className="flex flex-col items-center justify-center rounded-3xl border border-[#EAE3D5] bg-white p-4 text-center shadow-sm">
            <div className="mb-2 flex h-9 w-9 items-center justify-center rounded-full bg-[#D94E41]/12 text-[#D94E41]">
              <Clock className="h-4 w-4" />
            </div>
            <div className="text-2xl font-black text-[#D94E41]">{dueTotal}</div>
            <div className="text-xs font-semibold text-[#647084]">Đến hạn</div>
          </div>

          <div className="flex flex-col items-center justify-center rounded-3xl border border-[#EAE3D5] bg-white p-4 text-center shadow-sm">
            <div className="mb-2 flex h-9 w-9 items-center justify-center rounded-full bg-[#237A57]/12 text-[#237A57]">
              <ShieldCheck className="h-4 w-4" />
            </div>
            <div className="text-2xl font-black text-[#237A57]">{summary.masteredCount}</div>
            <div className="text-xs font-semibold text-[#647084]">Đã thuộc</div>
          </div>

          <button
            onClick={() => onNavigate('sync')}
            className="flex cursor-pointer flex-col items-center justify-center rounded-3xl border border-[#EAE3D5] bg-white p-4 text-center shadow-sm transition hover:border-[#E09F3E]/50"
          >
            <div className="mb-2 flex h-9 w-9 items-center justify-center rounded-full bg-[#E09F3E]/15 text-[#B87A1E]">
              <CloudUpload className="h-4 w-4" />
            </div>
            <div className="text-2xl font-black text-[#B87A1E]">{summary.unsyncedChanges}</div>
            <div className="text-xs font-semibold text-[#647084]">Chờ Sync</div>
          </button>
        </div>
      </div>

      {/* Bento Modules */}
      <div>
        <div className="mb-3 flex items-center justify-between">
          <h2 className="text-lg font-black tracking-tight text-[#14213D]">Khu vực học tập</h2>
          <HankoStamp text={'初級\nN5'} size={36} />
        </div>

        <div className="grid gap-4 sm:grid-cols-2 lg:grid-cols-4">
          {[
            {
              badge: 'あ',
              title: 'Kana Studio',
              desc: `${summary.totalKana} chữ • Tập viết nét`,
              color: '#14213D',
              onClick: () => onNavigate('kana'),
            },
            {
              badge: '漢',
              title: 'Từ vựng & Kanji',
              desc: `${summary.totalVocab} từ • ${summary.totalKanji} Kanji N5`,
              color: '#D94E41',
              onClick: () => onNavigate('study'),
            },
            {
              badge: '文',
              title: 'Ngữ pháp N5',
              desc: `${summary.totalGrammar} mẫu câu cốt lõi`,
              color: '#237A57',
              onClick: () => onNavigate('grammar'),
            },
            {
              badge: '試',
              title: 'Quiz Nhanh',
              desc: 'Kiểm tra phản xạ 10 câu',
              color: '#E09F3E',
              onClick: onOpenQuiz,
            },
          ].map((item) => (
            <button
              key={item.title}
              onClick={item.onClick}
              className="group flex cursor-pointer flex-col justify-between rounded-3xl border border-[#EAE3D5] bg-white p-5 text-left shadow-sm transition hover:-translate-y-0.5 hover:shadow-md active:scale-[0.99]"
            >
              <div className="mb-5 flex items-center justify-between">
                <div
                  className="flex h-12 w-12 items-center justify-center rounded-2xl font-jp text-2xl font-black"
                  style={{ backgroundColor: `${item.color}18`, color: item.color }}
                >
                  {item.badge}
                </div>
                <span
                  className="flex h-8 w-8 items-center justify-center rounded-full transition group-hover:translate-x-0.5"
                  style={{ backgroundColor: `${item.color}12`, color: item.color }}
                >
                  <ArrowRight className="h-4 w-4" />
                </span>
              </div>
              <div>
                <div className="text-base font-extrabold text-[#14213D]">{item.title}</div>
                <div className="mt-0.5 text-xs font-medium text-[#647084]">{item.desc}</div>
              </div>
            </button>
          ))}
        </div>
      </div>
    </div>
  );
};
