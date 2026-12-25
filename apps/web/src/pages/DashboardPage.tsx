import React, { useMemo, useState } from 'react';
import {
  ArrowRight,
  Award,
  BookOpen,
  Brush,
  Clock,
  Flame,
  GraduationCap,
  Headphones,
  Languages,
  MessageCircle,
  Pin,
  Play,
  Plus,
  Puzzle,
  RefreshCw,
  ShieldCheck,
  Sparkles,
  X,
} from 'lucide-react';
import { DailyGoalRing, HankoStamp, WeeklyStreakStrip } from '../components/JapaneseArt';
import { useApp } from '../context/appContextDef';
import { computeGamificationSnapshot } from '../lib/gamification';
import { JLPT_LEVELS } from '../lib/jlptLevels';
import { computeTopicSummaries, makeTopicPinId } from '../lib/store';
import type { QuizMode } from './GrammarQuizPage';

export type NavTab = 'dashboard' | 'kana' | 'study' | 'grammar' | 'sync';

export const DashboardPage: React.FC<{
  onNavigate: (tab: NavTab) => void;
  onOpenLevelPicker: () => void;
  onStartStudy: (
    itemType: 'vocab' | 'kanji' | 'weak',
    topic?: string | null,
    lessonNumber?: number | null
  ) => void;
  onOpenQuiz: (mode?: QuizMode) => void;
}> = ({ onNavigate, onOpenLevelPicker, onStartStudy, onOpenQuiz }) => {
  const { content, settings, activeLevel, setActiveLevel, levelStats, summary, pinnedItems, togglePin } = useApp();
  const [pinModalOpen, setPinModalOpen] = useState(false);
  const [badgeModalOpen, setBadgeModalOpen] = useState(false);

  const currentLevelStats = levelStats.find((l) => l.level === activeLevel);
  const levelHasData = Boolean(currentLevelStats?.isReady);
  const activeMeta = JLPT_LEVELS.find((l) => l.code === activeLevel) ?? JLPT_LEVELS[0];
  const levelDialogues = useMemo(
    () => content.dialogues.filter((d) => d.jlpt_level === activeLevel),
    [content.dialogues, activeLevel]
  );

  const dueTotal = summary.dueVocabCount + summary.dueKanjiCount;
  const goalProgress = summary.todayReviews / Math.max(1, settings.dailyGoal);
  const gamification = useMemo(
    () => computeGamificationSnapshot(content, summary),
    [content, summary]
  );

  const vocabTopics = useMemo(
    () => computeTopicSummaries(content, 'vocab', activeLevel),
    // eslint-disable-next-line react-hooks/exhaustive-deps
    [activeLevel, content, summary.todayReviews, summary.masteredCount]
  );
  const kanjiTopics = useMemo(
    () => computeTopicSummaries(content, 'kanji', activeLevel),
    // eslint-disable-next-line react-hooks/exhaustive-deps
    [activeLevel, content, summary.todayReviews, summary.masteredCount]
  );

  const quickModes = useMemo(
    () => [
      {
        id: 'mode:kaiwa',
        title: 'Hội thoại Kaiwa',
        subtitle: `${levelDialogues.length} tình huống ${activeLevel}`,
        badge: '話',
        color: '#D94E41',
        icon: MessageCircle,
        onClick: () => onOpenQuiz('kaiwa'),
      },
      {
        id: 'mode:builder',
        title: 'Ghép câu Ngữ pháp',
        subtitle: `${summary.totalGrammar} mẫu ${activeLevel}`,
        badge: '文',
        color: '#237A57',
        icon: Puzzle,
        onClick: () => onOpenQuiz('builder'),
      },
      {
        id: 'mode:listening',
        title: 'Nghe & Chọn',
        subtitle: `Phản xạ nghe ${activeLevel}`,
        badge: '聴',
        color: '#14213D',
        icon: Headphones,
        onClick: () => onOpenQuiz('listening'),
      },
      {
        id: 'mode:jlpt',
        title: `Thi thử JLPT ${activeLevel}`,
        subtitle: 'Đề 4 kỹ năng bấm giờ',
        badge: '試',
        color: '#E09F3E',
        icon: GraduationCap,
        onClick: () => onOpenQuiz('jlpt'),
      },
      {
        id: 'mode:kana',
        title: 'Kana Studio',
        subtitle: `${summary.totalKana} chữ & tập viết`,
        badge: 'あ',
        color: '#14213D',
        icon: Languages,
        onClick: () => onNavigate('kana'),
      },
      {
        id: 'mode:grammar',
        title: `Ngữ pháp ${activeLevel}`,
        subtitle: `${summary.totalGrammar} mẫu câu`,
        badge: '法',
        color: '#237A57',
        icon: BookOpen,
        onClick: () => onNavigate('grammar'),
      },
      {
        id: 'mode:conjugation',
        title: 'Chia thể Động từ',
        subtitle: 'N5 → N4 (て・ない・Khả năng)',
        badge: '活',
        color: '#D94E41',
        icon: RefreshCw,
        onClick: () => onOpenQuiz('conjugation'),
      },
    ],
    [activeLevel, levelDialogues.length, onNavigate, onOpenQuiz, summary.totalGrammar, summary.totalKana]
  );

  const pinnedTopics = useMemo(() => {
    const results: Array<{
      pinId: string;
      type: 'vocab' | 'kanji';
      topic: string;
      lessonNumber?: number;
      startedCount: number;
      totalCount: number;
      dueCount: number;
      sampleChar: string;
    }> = [];

    for (const id of pinnedItems) {
      if (id.startsWith('topic:vocab:')) {
        const topic = id.slice('topic:vocab:'.length);
        const found = vocabTopics.find((t) => t.topic === topic);
        if (found) {
          results.push({ pinId: id, type: 'vocab', ...found });
        }
      } else if (id.startsWith('topic:kanji:')) {
        const topic = id.slice('topic:kanji:'.length);
        const found = kanjiTopics.find((t) => t.topic === topic);
        if (found) {
          results.push({ pinId: id, type: 'kanji', ...found });
        }
      }
    }
    return results;
  }, [pinnedItems, vocabTopics, kanjiTopics]);

  const nextPathTopic = useMemo(
    () =>
      vocabTopics.find((t) => t.startedCount < t.totalCount) ??
      vocabTopics[0] ??
      null,
    [vocabTopics]
  );

  const pinnedModes = useMemo(
    () => quickModes.filter((m) => pinnedItems.includes(m.id)),
    [quickModes, pinnedItems]
  );

  return (
    <div className="space-y-5">
      {/* Compact Study Control Hero */}
      <div
        className="relative overflow-hidden rounded-[28px] bg-[#14213D] p-6 text-white shadow-xl shadow-[#14213D]/20 md:p-7"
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
          <div className="space-y-3.5">
            <div className="flex flex-wrap items-center gap-2">
              <span className="inline-flex items-center gap-1.5 rounded-full bg-white/15 px-3 py-1 text-xs font-bold">
                <Flame className="h-3.5 w-3.5 text-[#FFCA62]" />
                {summary.streakDays} ngày streak
              </span>
              <span className="inline-flex items-center gap-1.5 rounded-full bg-[#E09F3E]/25 px-3 py-1 text-xs font-extrabold text-[#FFE2A8]">
                <Sparkles className="h-3.5 w-3.5" />
                {gamification.totalXp} XP • {gamification.rank.title}
              </span>
              <button
                type="button"
                onClick={onOpenLevelPicker}
                className="cursor-pointer rounded-full bg-[#D94E41] px-3 py-1 text-xs font-extrabold text-white transition hover:brightness-110"
              >
                JLPT {activeLevel} ▾
              </button>
            </div>

            <div>
              <h1 className="text-2xl font-black tracking-tight md:text-3xl">
                {!levelHasData
                  ? `Gói ${activeMeta.titleVi} sắp mở`
                  : dueTotal > 0
                    ? `${dueTotal} thẻ đang chờ ôn tập`
                    : 'Sẵn sàng mở khóa bài học hôm nay'}
              </h1>
              <p className="mt-1 text-sm text-white/75">
                {!levelHasData ? (
                  'Hiện hệ thống đã mở sẵn nội dung cho JLPT N5. Các cấp độ cao hơn sẽ cập nhật theo gói.'
                ) : (
                  <>
                    Còn <span className="font-bold text-white">{summary.newVocabAvailable}</span> từ mới{' '}
                    {activeLevel} chưa học •{' '}
                    {settings.token ? 'Đồng bộ đám mây đang bật' : 'Đang lưu trên trình duyệt'}
                  </>
                )}
              </p>
            </div>

            {!levelHasData ? (
              <div className="flex flex-wrap gap-2.5 pt-1">
                <button
                  onClick={() => setActiveLevel('N5')}
                  className="inline-flex cursor-pointer items-center gap-2 rounded-2xl bg-[#D94E41] px-5 py-3 text-sm font-extrabold text-white shadow-lg shadow-[#D94E41]/35 transition hover:brightness-110"
                >
                  <Play className="h-4 w-4 fill-current" />
                  Học JLPT N5 ngay
                </button>
              </div>
            ) : (
              <div className="flex flex-wrap gap-2.5 pt-1">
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
            )}
          </div>

          <DailyGoalRing
            progress={goalProgress}
            centerText={`${summary.todayReviews}`}
            subText={`/${settings.dailyGoal} thẻ`}
            size={100}
          />
        </div>
      </div>

      {/* Compact Study Control Metrics */}
      <div className="grid grid-cols-3 gap-3">
        <button
          onClick={() => onStartStudy('vocab')}
          className="flex cursor-pointer items-center gap-3 rounded-2xl border border-[#EAE3D5] bg-white p-4 text-left shadow-xs transition hover:border-[#D94E41]/40"
        >
          <div className="flex h-10 w-10 shrink-0 items-center justify-center rounded-xl bg-[#D94E41]/12 text-[#D94E41]">
            <Clock className="h-5 w-5" />
          </div>
          <div>
            <div className="text-xl font-black text-[#D94E41]">{dueTotal}</div>
            <div className="text-xs font-bold text-[#647084]">Đến hạn ôn</div>
          </div>
        </button>

        <button
          onClick={() => onNavigate('study')}
          className="flex cursor-pointer items-center gap-3 rounded-2xl border border-[#EAE3D5] bg-white p-4 text-left shadow-xs transition hover:border-[#237A57]/40"
        >
          <div className="flex h-10 w-10 shrink-0 items-center justify-center rounded-xl bg-[#237A57]/12 text-[#237A57]">
            <ShieldCheck className="h-5 w-5" />
          </div>
          <div>
            <div className="text-xl font-black text-[#237A57]">{summary.masteredCount}</div>
            <div className="text-xs font-bold text-[#647084]">Đã thuộc</div>
          </div>
        </button>

        <button
          onClick={() => (summary.weakCount > 0 ? onStartStudy('weak') : onNavigate('study'))}
          className="flex cursor-pointer items-center gap-3 rounded-2xl border border-[#EAE3D5] bg-white p-4 text-left shadow-xs transition hover:border-[#E09F3E]/50"
        >
          <div className="flex h-10 w-10 shrink-0 items-center justify-center rounded-xl bg-[#E09F3E]/15 text-[#B87A1E]">
            <RefreshCw className="h-5 w-5" />
          </div>
          <div>
            <div className="text-xl font-black text-[#B87A1E]">{summary.weakCount}</div>
            <div className="text-xs font-bold text-[#647084]">Thẻ hay quên</div>
          </div>
        </button>
      </div>

      {/* Guided Next Step Strip */}
      {levelHasData && nextPathTopic && (
        <div className="flex flex-wrap items-center justify-between gap-3 rounded-3xl border border-[#237A57]/25 bg-white px-5 py-4 shadow-xs">
          <div className="flex items-center gap-3.5">
            <div className="flex h-11 w-11 shrink-0 items-center justify-center rounded-2xl bg-[#237A57]/12 font-jp text-lg font-black text-[#237A57]">
              {nextPathTopic.sampleChar}
            </div>
            <div>
              <div className="text-[11px] font-extrabold tracking-wider text-[#237A57] uppercase">
                Chặng tiếp theo • JLPT {activeLevel}
              </div>
              <div className="text-sm font-black text-[#14213D]">
                {nextPathTopic.lessonNumber ? `Bài ${nextPathTopic.lessonNumber}: ` : ''}
                {nextPathTopic.topic} ({nextPathTopic.startedCount}/{nextPathTopic.totalCount} từ)
              </div>
            </div>
          </div>
          <div className="flex flex-wrap gap-2">
            <button
              onClick={() => onOpenQuiz('conjugation')}
              className="cursor-pointer rounded-xl border border-[#EAE3D5] bg-[#FAF8F3] px-3.5 py-2 text-xs font-extrabold text-[#14213D] hover:bg-[#EAE3D5]/50"
            >
              Chia thể Động từ
            </button>
            <button
              onClick={() =>
                onStartStudy('vocab', nextPathTopic.topic, nextPathTopic.lessonNumber ?? null)
              }
              className="inline-flex cursor-pointer items-center gap-1.5 rounded-xl bg-[#237A57] px-4 py-2 text-xs font-extrabold text-white transition hover:brightness-110"
            >
              Học chặng này <ArrowRight className="h-3.5 w-3.5" />
            </button>
          </div>
        </div>
      )}

      {/* Pinned Topics & Study Shortcuts */}
      <div className="rounded-3xl border border-[#EAE3D5] bg-white p-5 shadow-xs">
        <div className="mb-3.5 flex flex-wrap items-center justify-between gap-2">
          <div className="flex items-center gap-2">
            <Pin className="h-4 w-4 text-[#D94E41]" />
            <h2 className="text-base font-black text-[#14213D]">Đang ghim để học & ôn nhanh</h2>
          </div>
          <button
            onClick={() => setPinModalOpen(true)}
            className="inline-flex cursor-pointer items-center gap-1.5 rounded-xl border border-[#EAE3D5] bg-[#FAF8F3] px-3 py-1.5 text-xs font-extrabold text-[#14213D] hover:bg-[#EAE3D5]/50"
          >
            <Plus className="h-3.5 w-3.5 text-[#D94E41]" /> Ghim / Bỏ ghim
          </button>
        </div>

        {pinnedTopics.length === 0 && pinnedModes.length === 0 ? (
          <div className="rounded-2xl border border-dashed border-[#D8D0C0] bg-[#FAF8F3] p-6 text-center">
            <p className="text-sm font-bold text-[#647084]">
              Chưa ghim chủ đề hoặc bài luyện nào. Bấm "Ghim / Bỏ ghim" để đưa các phần cần học ra đây.
            </p>
          </div>
        ) : (
          <div className="space-y-3">
            {pinnedTopics.length > 0 && (
              <div className="grid gap-3 sm:grid-cols-2 lg:grid-cols-3">
                {pinnedTopics.map((item) => {
                  const pct =
                    item.totalCount > 0
                      ? Math.round((item.startedCount / item.totalCount) * 100)
                      : 0;
                  return (
                    <div
                      key={item.pinId}
                      className="flex flex-col justify-between rounded-2xl border border-[#EAE3D5] bg-[#FAF8F3]/70 p-4"
                    >
                      <div className="flex items-start justify-between gap-2">
                        <div className="flex items-center gap-3">
                          <div className="flex h-11 w-11 shrink-0 items-center justify-center rounded-xl bg-[#14213D]/8 font-jp text-lg font-black text-[#14213D]">
                            {item.sampleChar}
                          </div>
                          <div>
                            <div className="flex items-center gap-1.5">
                              <span className="rounded-md bg-[#14213D]/10 px-1.5 py-0.5 text-[10px] font-extrabold text-[#14213D] uppercase">
                                {item.type === 'vocab' ? 'Từ vựng' : 'Kanji'}
                              </span>
                              {item.dueCount > 0 && (
                                <span className="rounded-md bg-[#D94E41]/12 px-1.5 py-0.5 text-[10px] font-extrabold text-[#D94E41]">
                                  {item.dueCount} ôn
                                </span>
                              )}
                            </div>
                            <div className="mt-1 text-sm font-black text-[#14213D]">
                              {item.topic}
                            </div>
                          </div>
                        </div>
                        <button
                          onClick={() => togglePin(item.pinId)}
                          title="Bỏ ghim"
                          className="cursor-pointer rounded-lg p-1 text-[#D94E41] hover:bg-[#D94E41]/10"
                        >
                          <Pin className="h-3.5 w-3.5" />
                        </button>
                      </div>

                      <div className="mt-3 space-y-2">
                        <div className="flex justify-between text-[11px] font-semibold text-[#647084]">
                          <span>
                            Đã học {item.startedCount}/{item.totalCount}
                          </span>
                          <span className="font-bold text-[#237A57]">{pct}%</span>
                        </div>
                        <div className="h-1.5 w-full overflow-hidden rounded-full bg-[#14213D]/8">
                          <div
                            className="h-full rounded-full bg-[#237A57]"
                            style={{ width: `${pct}%` }}
                          />
                        </div>
                        <button
                          onClick={() =>
                            onStartStudy(item.type, item.topic, item.lessonNumber ?? null)
                          }
                          className="mt-1 inline-flex w-full cursor-pointer items-center justify-center gap-1.5 rounded-xl bg-[#D94E41] py-2 text-xs font-extrabold text-white transition hover:brightness-110"
                        >
                          <Play className="h-3 w-3 fill-current" /> Học / Ôn ngay
                        </button>
                      </div>
                    </div>
                  );
                })}
              </div>
            )}

            {pinnedModes.length > 0 && (
              <div className="grid gap-2.5 sm:grid-cols-2 lg:grid-cols-4">
                {pinnedModes.map((m) => {
                  const Icon = m.icon;
                  return (
                    <button
                      key={m.id}
                      onClick={m.onClick}
                      className="flex cursor-pointer items-center justify-between rounded-2xl border border-[#EAE3D5] bg-white p-3.5 text-left transition hover:border-[#14213D]/35"
                    >
                      <div className="flex items-center gap-2.5">
                        <div
                          className="flex h-9 w-9 shrink-0 items-center justify-center rounded-xl"
                          style={{ backgroundColor: `${m.color}16`, color: m.color }}
                        >
                          <Icon className="h-4.5 w-4.5" />
                        </div>
                        <div>
                          <div className="text-xs font-black text-[#14213D]">{m.title}</div>
                          <div className="text-[11px] font-medium text-[#647084]">{m.subtitle}</div>
                        </div>
                      </div>
                      <ArrowRight className="h-3.5 w-3.5 text-[#647084]" />
                    </button>
                  );
                })}
              </div>
            )}
          </div>
        )}
      </div>

      {/* Bento Learning Modules */}
      <div>
        <div className="mb-3 flex items-center justify-between">
          <h2 className="text-base font-black tracking-tight text-[#14213D]">Tất cả khu vực học tập</h2>
          <div className="flex items-center gap-2">
            <HankoStamp text={activeMeta.kanjiLabel} size={28} />
            <button
              onClick={() => setBadgeModalOpen(true)}
              className="inline-flex cursor-pointer items-center gap-1.5 rounded-full border border-[#EAE3D5] bg-white px-3 py-1 text-xs font-extrabold text-[#14213D] hover:border-[#D94E41]/40"
            >
              <Award className="h-3.5 w-3.5 text-[#D94E41]" />
              Cấp {gamification.rank.level} • {gamification.badges.filter((b) => b.unlocked).length}/
              {gamification.badges.length} Hanko
            </button>
          </div>
        </div>

        <div className="grid gap-3.5 sm:grid-cols-2 lg:grid-cols-4">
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
              title: `Từ & Kanji ${activeLevel}`,
              desc: `${summary.totalVocab} từ • ${summary.totalKanji} Kanji`,
              color: '#D94E41',
              onClick: () => onNavigate('study'),
            },
            {
              badge: '文',
              title: `Ngữ pháp & Kaiwa ${activeLevel}`,
              desc: `${summary.totalGrammar} mẫu • ${levelDialogues.length} hội thoại`,
              color: '#237A57',
              onClick: () => onNavigate('grammar'),
            },
            {
              badge: '試',
              title: `Thi thử JLPT ${activeLevel}`,
              desc: 'Từ vựng • Nghe • Ghép câu',
              color: '#E09F3E',
              onClick: () => onOpenQuiz('jlpt'),
            },
          ].map((item) => (
            <button
              key={item.title}
              onClick={item.onClick}
              className="group flex cursor-pointer flex-col justify-between rounded-3xl border border-[#EAE3D5] bg-white p-5 text-left shadow-xs transition hover:-translate-y-0.5 hover:shadow-md active:scale-[0.99]"
            >
              <div className="mb-4 flex items-center justify-between">
                <div
                  className="flex h-11 w-11 items-center justify-center rounded-2xl font-jp text-xl font-black"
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
                <div className="text-sm font-extrabold text-[#14213D]">{item.title}</div>
                <div className="mt-0.5 text-xs font-medium text-[#647084]">{item.desc}</div>
              </div>
            </button>
          ))}
        </div>
      </div>

      {/* Pin Picker Modal */}
      {pinModalOpen && (
        <div className="fixed inset-0 z-50 flex items-center justify-center bg-[#14213D]/55 p-4 backdrop-blur-xs">
          <div className="flex max-h-[85vh] w-full max-w-xl flex-col rounded-[28px] border border-[#EAE3D5] bg-[#F6F3EC] p-6 shadow-2xl">
            <div className="mb-4 flex items-center justify-between">
              <div>
                <h3 className="text-lg font-black text-[#14213D]">Ghim mục lên Trang chủ</h3>
                <p className="text-xs text-[#647084]">
                  Chọn các chế độ luyện tập hoặc chủ đề bạn muốn ưu tiên học và ôn hằng ngày.
                </p>
              </div>
              <button
                onClick={() => setPinModalOpen(false)}
                className="cursor-pointer rounded-xl bg-white p-2 text-[#647084]"
              >
                <X className="h-4 w-4" />
              </button>
            </div>

            <div className="flex-1 space-y-4 overflow-y-auto pr-1">
              <div>
                <div className="mb-2 text-xs font-extrabold text-[#647084] uppercase">
                  Chế độ học & luyện tập nhanh
                </div>
                <div className="grid gap-2 sm:grid-cols-2">
                  {quickModes.map((m) => {
                    const active = pinnedItems.includes(m.id);
                    return (
                      <button
                        key={m.id}
                        onClick={() => togglePin(m.id)}
                        className={`flex cursor-pointer items-center justify-between rounded-2xl border p-3 text-left transition ${
                          active
                            ? 'border-[#D94E41] bg-[#FFF8F5]'
                            : 'border-[#EAE3D5] bg-white'
                        }`}
                      >
                        <span className="text-xs font-extrabold text-[#14213D]">{m.title}</span>
                        <Pin
                          className={`h-3.5 w-3.5 ${
                            active ? 'text-[#D94E41]' : 'text-[#647084]/40'
                          }`}
                        />
                      </button>
                    );
                  })}
                </div>
              </div>

              <div>
                <div className="mb-2 text-xs font-extrabold text-[#647084] uppercase">
                  Chủ đề Từ vựng {activeLevel}
                </div>
                <div className="grid gap-2 sm:grid-cols-2">
                  {vocabTopics.map((t) => {
                    const pinId = makeTopicPinId('vocab', t.topic);
                    const active = pinnedItems.includes(pinId);
                    return (
                      <button
                        key={pinId}
                        onClick={() => togglePin(pinId)}
                        className={`flex cursor-pointer items-center justify-between rounded-2xl border p-3 text-left transition ${
                          active
                            ? 'border-[#D94E41] bg-[#FFF8F5]'
                            : 'border-[#EAE3D5] bg-white'
                        }`}
                      >
                        <div>
                          <div className="text-xs font-extrabold text-[#14213D]">{t.topic}</div>
                          <div className="text-[11px] text-[#647084]">
                            {t.startedCount}/{t.totalCount} từ
                          </div>
                        </div>
                        <Pin
                          className={`h-3.5 w-3.5 ${
                            active ? 'text-[#D94E41]' : 'text-[#647084]/40'
                          }`}
                        />
                      </button>
                    );
                  })}
                </div>
              </div>

              <div>
                <div className="mb-2 text-xs font-extrabold text-[#647084] uppercase">
                  Chủ đề Kanji {activeLevel}
                </div>
                <div className="grid gap-2 sm:grid-cols-2">
                  {kanjiTopics.map((t) => {
                    const pinId = makeTopicPinId('kanji', t.topic);
                    const active = pinnedItems.includes(pinId);
                    return (
                      <button
                        key={pinId}
                        onClick={() => togglePin(pinId)}
                        className={`flex cursor-pointer items-center justify-between rounded-2xl border p-3 text-left transition ${
                          active
                            ? 'border-[#D94E41] bg-[#FFF8F5]'
                            : 'border-[#EAE3D5] bg-white'
                        }`}
                      >
                        <div>
                          <div className="text-xs font-extrabold text-[#14213D]">{t.topic}</div>
                          <div className="text-[11px] text-[#647084]">
                            {t.startedCount}/{t.totalCount} chữ
                          </div>
                        </div>
                        <Pin
                          className={`h-3.5 w-3.5 ${
                            active ? 'text-[#D94E41]' : 'text-[#647084]/40'
                          }`}
                        />
                      </button>
                    );
                  })}
                </div>
              </div>
            </div>
          </div>
        </div>
      )}

      {/* Optional Rank, Hanko & 7-Day Details Modal */}
      {badgeModalOpen && (
        <div className="fixed inset-0 z-50 flex items-center justify-center bg-[#14213D]/55 p-4 backdrop-blur-xs">
          <div className="max-h-[85vh] w-full max-w-xl overflow-y-auto rounded-[28px] border border-[#EAE3D5] bg-[#F6F3EC] p-6 shadow-2xl">
            <div className="mb-4 flex items-center justify-between">
              <div className="flex items-center gap-3">
                <div className="flex h-11 w-11 items-center justify-center rounded-xl bg-[#14213D] font-jp text-base font-black text-[#FFCA62]">
                  {gamification.rank.kanjiTitle}
                </div>
                <div>
                  <div className="text-base font-black text-[#14213D]">
                    Cấp {gamification.rank.level}: {gamification.rank.title} ({gamification.totalXp} XP)
                  </div>
                  <div className="text-xs text-[#647084]">
                    {gamification.rank.nextXp
                      ? `Cần thêm ${gamification.xpToNext} XP để lên cấp`
                      : 'Cảnh giới cao nhất Nihongo Flow!'}
                  </div>
                </div>
              </div>
              <button
                onClick={() => setBadgeModalOpen(false)}
                className="cursor-pointer rounded-xl bg-white p-2 text-[#647084]"
              >
                <X className="h-4 w-4" />
              </button>
            </div>

            <div className="mb-4 rounded-2xl border border-[#EAE3D5] bg-white p-4">
              <div className="mb-2 text-xs font-extrabold text-[#14213D]">7 ngày gần nhất</div>
              <WeeklyStreakStrip countsByDate={summary.recentDailyReviews} />
            </div>

            <div className="grid gap-2.5 sm:grid-cols-2">
              {gamification.badges.map((badge) => (
                <div
                  key={badge.id}
                  className={`flex items-center gap-3 rounded-2xl border p-3 ${
                    badge.unlocked
                      ? 'border-[#D94E41]/30 bg-white'
                      : 'border-[#EAE3D5] bg-white/60 opacity-75'
                  }`}
                >
                  <div className={badge.unlocked ? '' : 'grayscale opacity-45'}>
                    <HankoStamp
                      text={badge.stampChar}
                      size={38}
                      color={badge.unlocked ? '#C83E31' : '#94A3B8'}
                    />
                  </div>
                  <div className="min-w-0 flex-1">
                    <div className="text-xs font-black text-[#14213D]">{badge.title}</div>
                    <div className="text-[11px] text-[#647084]">{badge.description}</div>
                    <div className="mt-0.5 text-[10px] font-bold text-[#237A57]">
                      {badge.unlocked ? 'Đã đóng dấu' : badge.progressText}
                    </div>
                  </div>
                </div>
              ))}
            </div>
          </div>
        </div>
      )}
    </div>
  );
};
