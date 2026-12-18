import React, { useMemo } from 'react';
import {
  ArrowRight,
  Award,
  Brush,
  Clock,
  CloudUpload,
  Compass,
  Flame,
  GraduationCap,
  Headphones,
  MessageCircle,
  Play,
  Puzzle,
  RefreshCw,
  ShieldCheck,
  Sparkles,
} from 'lucide-react';
import {
  ActivityHeatmap12Weeks,
  DailyGoalRing,
  HankoStamp,
  WeeklyStreakStrip,
} from '../components/JapaneseArt';
import { useApp } from '../context/AppContext';
import { computeGamificationSnapshot } from '../lib/gamification';
import type { QuizMode } from './GrammarQuizPage';

export type NavTab = 'dashboard' | 'kana' | 'study' | 'grammar' | 'sync';

export const DashboardPage: React.FC<{
  onNavigate: (tab: NavTab) => void;
  onStartStudy: (itemType: 'vocab' | 'kanji' | 'weak') => void;
  onOpenQuiz: (mode?: QuizMode) => void;
}> = ({ onNavigate, onStartStudy, onOpenQuiz }) => {
  const { content, settings, summary } = useApp();
  const dueTotal = summary.dueVocabCount + summary.dueKanjiCount;
  const goalProgress = summary.todayReviews / Math.max(1, settings.dailyGoal);
  const gamification = useMemo(
    () => computeGamificationSnapshot(content, summary),
    [content, summary]
  );

  const startedVocab = Math.max(0, summary.totalVocab - summary.newVocabAvailable);
  const vocabPercent = summary.totalVocab > 0 ? Math.round((startedVocab / summary.totalVocab) * 100) : 0;

  return (
    <div className="space-y-6">
      {/* Hero Japanese Card */}
      <div
        className="relative overflow-hidden rounded-[28px] bg-[#14213D] p-6 text-white shadow-xl shadow-[#14213D]/20 md:p-8"
        style={{ background: 'linear-gradient(135deg, #121E38 0%, #1F3864 100%)' }}
      >
        <div className="seigaiha-bg pointer-events-none absolute inset-0" />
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
              <span className="inline-flex items-center gap-1.5 rounded-full bg-[#E09F3E]/25 px-3 py-1 text-xs font-extrabold text-[#FFE2A8]">
                <Sparkles className="h-3.5 w-3.5" />
                {gamification.totalXp} XP • {gamification.rank.title}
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
              {summary.weakCount > 0 && (
                <button
                  onClick={() => onStartStudy('weak')}
                  className="inline-flex cursor-pointer items-center gap-2 rounded-2xl border border-[#FFCA62]/50 bg-[#FFCA62]/20 px-4 py-3 text-sm font-extrabold text-[#FFE6AE] transition hover:bg-[#FFCA62]/30 active:scale-[0.98]"
                >
                  <RefreshCw className="h-4 w-4" />
                  Ôn {summary.weakCount} thẻ hay quên
                </button>
              )}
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

      {/* Weekly Streak + 12-Week Heatmap + 3 Metrics */}
      <div className="grid gap-4 lg:grid-cols-12">
        <div className="space-y-4 rounded-3xl border border-[#EAE3D5] bg-white p-5 shadow-sm lg:col-span-6">
          <div className="flex items-center justify-between">
            <h2 className="text-sm font-extrabold text-[#14213D]">Nhịp học 7 ngày & Biểu đồ nhiệt</h2>
            <span className="rounded-full bg-[#D94E41]/10 px-3 py-1 text-xs font-bold text-[#D94E41]">
              {summary.todayReviews} lượt hôm nay
            </span>
          </div>
          <WeeklyStreakStrip countsByDate={summary.recentDailyReviews} />
          <div className="border-t border-[#EAE3D5] pt-3">
            <ActivityHeatmap12Weeks countsByDate={summary.recentDailyReviews} />
          </div>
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

      {/* Guided Learning Path */}
      <div className="rounded-3xl border border-[#EAE3D5] bg-white p-5 shadow-sm">
        <div className="mb-3 flex flex-wrap items-center justify-between gap-2">
          <div className="flex items-center gap-2">
            <Compass className="h-4.5 w-4.5 text-[#D94E41]" />
            <h2 className="text-sm font-black text-[#14213D]">Lộ trình chinh phục JLPT N5</h2>
          </div>
          <span className="rounded-full bg-[#237A57]/12 px-2.5 py-0.5 text-[11px] font-extrabold text-[#237A57]">
            Từ vựng: {vocabPercent}% • {gamification.completedTopicsCount} chủ đề trọn vẹn
          </span>
        </div>
        <div className="grid gap-2.5 sm:grid-cols-2 lg:grid-cols-5">
          {[
            {
              step: 'Chặng 1',
              title: 'Bảng chữ Kana',
              sub: `${summary.totalKana} chữ & nét viết`,
              done: startedVocab > 0,
              onClick: () => onNavigate('kana'),
            },
            {
              step: 'Chặng 2',
              title: 'Từ vựng chủ đề',
              sub: `${startedVocab}/${summary.totalVocab} từ đã mở`,
              done: vocabPercent >= 50,
              onClick: () => onNavigate('study'),
            },
            {
              step: 'Chặng 3',
              title: '109 Kanji & Nét',
              sub: 'Tập viết & bộ thủ',
              done: gamification.completedTopicsCount >= 1,
              onClick: () => onNavigate('study'),
            },
            {
              step: 'Chặng 4',
              title: 'Ngữ pháp & Kaiwa',
              sub: `${summary.totalGrammar} mẫu • ${content.dialogues.length} hội thoại`,
              done: false,
              onClick: () => onOpenQuiz('kaiwa'),
            },
            {
              step: 'Chặng 5',
              title: 'Thi thử JLPT N5',
              sub: 'Đề tổng hợp 4 kỹ năng',
              done: false,
              onClick: () => onOpenQuiz('jlpt'),
            },
          ].map((stage) => (
            <button
              key={stage.step}
              onClick={stage.onClick}
              className={`cursor-pointer rounded-2xl border p-3.5 text-left transition hover:-translate-y-0.5 ${
                stage.done
                  ? 'border-[#237A57]/35 bg-[#237A57]/6'
                  : 'border-[#EAE3D5] bg-[#FAF8F3] hover:border-[#14213D]/30'
              }`}
            >
              <div className="flex items-center justify-between text-[10px] font-extrabold uppercase">
                <span className="text-[#D94E41]">{stage.step}</span>
                {stage.done && <span className="text-[#237A57]">Đạt mốc ✓</span>}
              </div>
              <div className="mt-1 text-sm font-black text-[#14213D]">{stage.title}</div>
              <div className="mt-0.5 text-[11px] font-medium text-[#647084]">{stage.sub}</div>
            </button>
          ))}
        </div>
      </div>

      {/* Rank & Hanko Badges */}
      <div className="rounded-3xl border border-[#EAE3D5] bg-white p-5 shadow-sm">
        <div className="flex flex-wrap items-center justify-between gap-4">
          <div className="flex items-center gap-3.5">
            <div className="flex h-13 w-13 items-center justify-center rounded-2xl bg-[#14213D] font-jp text-lg font-black text-[#FFCA62]">
              {gamification.rank.kanjiTitle}
            </div>
            <div>
              <div className="flex items-center gap-2">
                <span className="text-base font-black text-[#14213D]">
                  Cấp {gamification.rank.level}: {gamification.rank.title}
                </span>
                <span className="rounded-full bg-[#E09F3E]/15 px-2.5 py-0.5 text-[11px] font-extrabold text-[#B87A1E]">
                  {gamification.totalXp} XP
                </span>
              </div>
              <div className="mt-1 text-xs font-semibold text-[#647084]">
                {gamification.rank.nextXp
                  ? `Cần thêm ${gamification.xpToNext} XP để lên hạng tiếp theo`
                  : 'Đã đạt cảnh giới cao nhất JLPT N5!'}
              </div>
            </div>
          </div>

          <div className="w-full max-w-xs">
            <div className="h-2.5 w-full overflow-hidden rounded-full bg-[#F6F3EC]">
              <div
                className="h-full rounded-full bg-gradient-to-r from-[#D94E41] to-[#E09F3E] transition-all"
                style={{ width: `${Math.round(gamification.rankProgress * 100)}%` }}
              />
            </div>
          </div>
        </div>

        <div className="mt-5">
          <div className="mb-3 flex items-center gap-2 text-xs font-extrabold tracking-wide text-[#647084] uppercase">
            <Award className="h-4 w-4 text-[#D94E41]" />
            Bộ sưu tập Con dấu Hanko (
            {gamification.badges.filter((b) => b.unlocked).length}/{gamification.badges.length})
          </div>
          <div className="grid gap-3 sm:grid-cols-2 lg:grid-cols-3">
            {gamification.badges.map((badge) => (
              <div
                key={badge.id}
                className={`flex items-center gap-3 rounded-2xl border p-3.5 transition ${
                  badge.unlocked
                    ? 'border-[#D94E41]/30 bg-[#FFF8F5]'
                    : 'border-[#EAE3D5] bg-[#FAF8F3]/60 opacity-75'
                }`}
              >
                <div className={badge.unlocked ? '' : 'grayscale opacity-45'}>
                  <HankoStamp
                    text={badge.stampChar}
                    size={42}
                    color={badge.unlocked ? '#C83E31' : '#94A3B8'}
                  />
                </div>
                <div className="min-w-0 flex-1">
                  <div className="flex items-center justify-between gap-2">
                    <span className="truncate text-sm font-black text-[#14213D]">
                      {badge.title}
                    </span>
                    <span
                      className={`shrink-0 rounded-full px-2 py-0.5 text-[10px] font-extrabold ${
                        badge.unlocked
                          ? 'bg-[#237A57]/12 text-[#237A57]'
                          : 'bg-[#14213D]/8 text-[#647084]'
                      }`}
                    >
                      {badge.unlocked ? 'Đã đóng dấu' : badge.progressText}
                    </span>
                  </div>
                  <p className="mt-0.5 text-[11px] leading-snug text-[#647084]">
                    {badge.description}
                  </p>
                </div>
              </div>
            ))}
          </div>
        </div>
      </div>

      {/* Quick Arcade Modes */}
      <div className="grid gap-3 sm:grid-cols-2 lg:grid-cols-4">
        <button
          onClick={() => onOpenQuiz('kaiwa')}
          className="flex cursor-pointer items-center justify-between rounded-3xl border border-[#EAE3D5] bg-white p-4 text-left shadow-sm transition hover:-translate-y-0.5 hover:border-[#D94E41]/40"
        >
          <div className="flex items-center gap-3">
            <div className="flex h-10 w-10 items-center justify-center rounded-2xl bg-[#D94E41]/12 text-[#D94E41]">
              <MessageCircle className="h-5 w-5" />
            </div>
            <div>
              <div className="text-sm font-black text-[#14213D]">Hội thoại Kaiwa</div>
              <div className="text-[11px] font-medium text-[#647084]">
                {content.dialogues.length} tình huống thực tế
              </div>
            </div>
          </div>
          <ArrowRight className="h-4 w-4 text-[#647084]" />
        </button>

        <button
          onClick={() => onOpenQuiz('jlpt')}
          className="flex cursor-pointer items-center justify-between rounded-3xl border border-[#EAE3D5] bg-white p-4 text-left shadow-sm transition hover:-translate-y-0.5 hover:border-[#E09F3E]/50"
        >
          <div className="flex items-center gap-3">
            <div className="flex h-10 w-10 items-center justify-center rounded-2xl bg-[#E09F3E]/15 text-[#B87A1E]">
              <GraduationCap className="h-5 w-5" />
            </div>
            <div>
              <div className="text-sm font-black text-[#14213D]">Thi thử JLPT N5</div>
              <div className="text-[11px] font-medium text-[#647084]">
                12 câu tổng hợp • Bấm giờ
              </div>
            </div>
          </div>
          <ArrowRight className="h-4 w-4 text-[#647084]" />
        </button>

        <button
          onClick={() => onOpenQuiz('listening')}
          className="flex cursor-pointer items-center justify-between rounded-3xl border border-[#EAE3D5] bg-white p-4 text-left shadow-sm transition hover:-translate-y-0.5 hover:border-[#14213D]/35"
        >
          <div className="flex items-center gap-3">
            <div className="flex h-10 w-10 items-center justify-center rounded-2xl bg-[#14213D]/10 text-[#14213D]">
              <Headphones className="h-5 w-5" />
            </div>
            <div>
              <div className="text-sm font-black text-[#14213D]">Nghe & Chọn</div>
              <div className="text-[11px] font-medium text-[#647084]">
                Phản xạ âm thanh • +XP
              </div>
            </div>
          </div>
          <ArrowRight className="h-4 w-4 text-[#647084]" />
        </button>

        <button
          onClick={() => onOpenQuiz('builder')}
          className="flex cursor-pointer items-center justify-between rounded-3xl border border-[#EAE3D5] bg-white p-4 text-left shadow-sm transition hover:-translate-y-0.5 hover:border-[#237A57]/40"
        >
          <div className="flex items-center gap-3">
            <div className="flex h-10 w-10 items-center justify-center rounded-2xl bg-[#237A57]/12 text-[#237A57]">
              <Puzzle className="h-5 w-5" />
            </div>
            <div>
              <div className="text-sm font-black text-[#14213D]">Ghép câu Ngữ pháp</div>
              <div className="text-[11px] font-medium text-[#647084]">
                Xếp mảnh từ chuẩn N5
              </div>
            </div>
          </div>
          <ArrowRight className="h-4 w-4 text-[#647084]" />
        </button>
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
              desc: `${summary.totalVocab} từ • ${summary.totalKanji} Kanji + Tập viết`,
              color: '#D94E41',
              onClick: () => onNavigate('study'),
            },
            {
              badge: '文',
              title: 'Ngữ pháp & Kaiwa',
              desc: `${summary.totalGrammar} mẫu • ${content.dialogues.length} hội thoại`,
              color: '#237A57',
              onClick: () => onNavigate('grammar'),
            },
            {
              badge: '試',
              title: 'Quiz & Thi thử N5',
              desc: 'Từ vựng • Nghe • Ghép câu • Đề N5',
              color: '#E09F3E',
              onClick: () => onOpenQuiz('vocab'),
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
