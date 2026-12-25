import React, { lazy, Suspense, useState } from 'react';
import { BookOpen, Cloud, Home, Languages, Layers } from 'lucide-react';
import { LevelSwitcherBadge, LevelSwitcherModal } from './components/LevelSwitcherModal';
import { AppProvider } from './context/AppContext';
import { useApp } from './context/appContextDef';
import { DashboardPage, type NavTab } from './pages/DashboardPage';
import type { QuizMode } from './pages/GrammarQuizPage';

const AccountSyncPage = lazy(() =>
  import('./pages/AccountSyncPage').then((m) => ({ default: m.AccountSyncPage }))
);
const GrammarQuizPage = lazy(() =>
  import('./pages/GrammarQuizPage').then((m) => ({ default: m.GrammarQuizPage }))
);
const KanaPage = lazy(() =>
  import('./pages/KanaPage').then((m) => ({ default: m.KanaPage }))
);
const PasswordResetPage = lazy(() =>
  import('./pages/PasswordResetPage').then((m) => ({ default: m.PasswordResetPage }))
);
const StudyPage = lazy(() =>
  import('./pages/StudyPage').then((m) => ({ default: m.StudyPage }))
);

const PageLoadingFallback: React.FC = () => (
  <div className="flex min-h-[240px] items-center justify-center rounded-3xl border border-[#EAE3D5] bg-white/70 p-8 text-sm font-bold text-[#647084]">
    Đang tải nội dung…
  </div>
);

const NAV_ITEMS: Array<{ id: NavTab; label: string; icon: React.ComponentType<{ className?: string }> }> = [
  { id: 'dashboard', label: 'Tổng quan', icon: Home },
  { id: 'kana', label: 'Kana Studio', icon: Languages },
  { id: 'study', label: 'Từ & Kanji', icon: Layers },
  { id: 'grammar', label: 'Ngữ pháp', icon: BookOpen },
  { id: 'sync', label: 'Đồng bộ', icon: Cloud },
];

const AppShell: React.FC = () => {
  const { settings, summary } = useApp();
  const [levelModalOpen, setLevelModalOpen] = useState(false);
  const [tab, setTab] = useState<NavTab>('dashboard');
  const [studySessionConfig, setStudySessionConfig] = useState<{
    type: 'vocab' | 'kanji' | 'weak';
    topic?: string | null;
    lessonNumber?: number | null;
  } | null>(null);
  const [openQuiz, setOpenQuiz] = useState<QuizMode | null>(null);

  return (
    <div className="min-h-screen bg-[#F6F3EC] text-[#14213D]">
      <div className="mx-auto flex max-w-7xl flex-col md:flex-row">
        {/* Desktop Sidebar */}
        <aside className="hidden md:sticky md:top-0 md:flex md:h-screen md:w-64 md:shrink-0 md:flex-col md:justify-between md:border-r md:border-[#EAE3D5] md:bg-white/80 md:p-5 md:backdrop-blur-md">
          <div className="space-y-6">
            <div className="flex items-center gap-3 px-1">
              <img src="/app_icon.png" alt="Nihongo Flow" className="h-11 w-11 rounded-2xl shadow-sm" />
              <div>
                <div className="text-lg font-black tracking-tight text-[#14213D]">Nihongo Flow</div>
                <div className="text-[11px] font-bold text-[#647084]">Học tiếng Nhật thông minh</div>
              </div>
            </div>

            <LevelSwitcherBadge onClick={() => setLevelModalOpen(true)} />

            <nav className="space-y-1.5">
              {NAV_ITEMS.map((item) => {
                const Icon = item.icon;
                const active = tab === item.id;
                return (
                  <button
                    key={item.id}
                    onClick={() => {
                      setStudySessionConfig(null);
                      setOpenQuiz(null);
                      setTab(item.id);
                    }}
                    className={`flex w-full cursor-pointer items-center gap-3 rounded-2xl px-4 py-3 text-sm font-bold transition ${
                      active
                        ? 'bg-[#D94E41]/12 text-[#D94E41]'
                        : 'text-[#647084] hover:bg-[#14213D]/5 hover:text-[#14213D]'
                    }`}
                  >
                    <Icon className="h-4.5 w-4.5" />
                    <span>{item.label}</span>
                  </button>
                );
              })}
            </nav>
          </div>

          {/* Sidebar Sync Status Card */}
          <button
            onClick={() => setTab('sync')}
            className="cursor-pointer rounded-2xl border border-[#EAE3D5] bg-[#F6F3EC] p-3.5 text-left transition hover:border-[#14213D]/30"
          >
            <div className="flex items-center gap-2 text-xs font-extrabold text-[#14213D]">
              <span
                className={`h-2.5 w-2.5 rounded-full ${
                  settings.token
                    ? summary.unsyncedChanges === 0
                      ? 'bg-[#237A57]'
                      : 'bg-[#E09F3E]'
                    : 'bg-gray-400'
                }`}
              />
              {settings.user ? settings.user.name : 'Chế độ Offline'}
            </div>
            <div className="mt-1 text-[11px] text-[#647084]">
              {settings.token
                ? `${summary.unsyncedChanges} thay đổi chưa đồng bộ`
                : 'Đăng nhập để đồng bộ tiến độ'}
            </div>
          </button>
        </aside>

        {/* Main Content */}
        <main className="flex-1 px-4 pt-5 pb-24 md:px-8 md:py-8">
          {/* Mobile Top Header */}
          <div className="mb-5 flex items-center justify-between md:hidden">
            <div className="flex items-center gap-2.5">
              <img src="/app_icon.png" alt="Nihongo Flow" className="h-9 w-9 rounded-xl" />
              <span className="text-lg font-black text-[#14213D]">Nihongo Flow</span>
            </div>
            <div className="flex items-center gap-2">
              <LevelSwitcherBadge compact onClick={() => setLevelModalOpen(true)} />
              <button
                onClick={() => setTab('sync')}
                className="inline-flex items-center gap-1.5 rounded-full border border-[#EAE3D5] bg-white px-3 py-1.5 text-xs font-bold"
              >
                <span
                  className={`h-2 w-2 rounded-full ${
                    settings.token ? 'bg-[#237A57]' : 'bg-gray-400'
                  }`}
                />
                {settings.token ? 'Cloud' : 'Offline'}
              </button>
            </div>
          </div>

          <Suspense fallback={<PageLoadingFallback />}>
            {tab === 'dashboard' && (
              <DashboardPage
                onNavigate={setTab}
                onOpenLevelPicker={() => setLevelModalOpen(true)}
                onStartStudy={(type, topic, lessonNumber) => {
                  setStudySessionConfig({ type, topic, lessonNumber });
                  setTab('study');
                }}
                onOpenQuiz={(mode = 'vocab') => {
                  setOpenQuiz(mode);
                  setTab('grammar');
                }}
              />
            )}
            {tab === 'kana' && <KanaPage />}
            {tab === 'study' && (
              <StudyPage
                initialSessionType={studySessionConfig?.type ?? null}
                initialTopic={studySessionConfig?.topic ?? null}
                initialLesson={studySessionConfig?.lessonNumber ?? null}
                onOpenLevelPicker={() => setLevelModalOpen(true)}
                onClearInitialSession={() => setStudySessionConfig(null)}
              />
            )}
            {tab === 'grammar' && (
              <GrammarQuizPage
                initialQuizMode={openQuiz}
                onOpenLevelPicker={() => setLevelModalOpen(true)}
                onClearQuizOpen={() => setOpenQuiz(null)}
              />
            )}
            {tab === 'sync' && <AccountSyncPage />}
          </Suspense>
        </main>
      </div>

      {/* Mobile Bottom Capsule Dock */}
      <nav className="fixed inset-x-3 bottom-3 z-40 rounded-3xl border border-[#EAE3D5] bg-white/95 p-1.5 shadow-xl shadow-[#14213D]/15 backdrop-blur-md md:hidden">
        <div className="grid grid-cols-5 gap-1">
          {NAV_ITEMS.map((item) => {
            const Icon = item.icon;
            const active = tab === item.id;
            return (
              <button
                key={item.id}
                onClick={() => {
                  setStudySessionConfig(null);
                  setOpenQuiz(null);
                  setTab(item.id);
                }}
                className={`flex cursor-pointer flex-col items-center justify-center rounded-2xl py-2 text-[10px] font-bold transition ${
                  active ? 'bg-[#D94E41]/12 text-[#D94E41]' : 'text-[#647084]'
                }`}
              >
                <Icon className="mb-0.5 h-4 w-4" />
                {item.label}
              </button>
            );
          })}
        </div>
      </nav>

      <LevelSwitcherModal open={levelModalOpen} onClose={() => setLevelModalOpen(false)} />
    </div>
  );
};

export function App() {
  if (window.location.pathname.startsWith('/reset-password/')) {
    return (
      <Suspense fallback={<PageLoadingFallback />}>
        <PasswordResetPage />
      </Suspense>
    );
  }

  return (
    <AppProvider>
      <AppShell />
    </AppProvider>
  );
}

export default App;
