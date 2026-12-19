import React, { createContext, useCallback, useContext, useEffect, useMemo, useState } from 'react';
import { ApiError, apiClient, DEFAULT_API_URL } from '../lib/api';
import { loadBonusXp, setBonusXpMax } from '../lib/gamification';
import { normalizeJlptLevel, type JlptLevel } from '../lib/jlptLevels';
import {
  applyServerSyncResponse,
  buildPendingSyncPayload,
  computeDashboardSummary,
  computeLevelStats,
  formatLocalDate,
  loadContentBundle,
  loadPinnedItems,
  loadSettings,
  mergeItemsById,
  resetAllLocalProgress,
  saveContentBundle,
  savePinnedItems,
  saveSettings,
  type AppSettings,
  type ContentBundle,
  type DashboardSummary,
  type LevelContentStats,
} from '../lib/store';

interface AppContextValue {
  content: ContentBundle;
  settings: AppSettings;
  activeLevel: JlptLevel;
  setActiveLevel: (level: JlptLevel) => void;
  levelStats: LevelContentStats[];
  summary: DashboardSummary;
  pinnedItems: string[];
  togglePin: (pinId: string) => void;
  googleClientId: string | null;
  refreshSummary: () => void;
  updateSettings: (patch: Partial<AppSettings>) => void;
  login: (email: string, password: string) => Promise<string>;
  register: (name: string, email: string, password: string) => Promise<string>;
  googleLogin: (idToken: string) => Promise<string>;
  logout: () => Promise<void>;
  sendVerification: () => Promise<string>;
  deleteAccount: () => Promise<void>;
  syncNow: () => Promise<string>;
  refreshContentFromServer: (level?: JlptLevel) => Promise<string>;
  resetProgress: () => void;
}

const AppContext = createContext<AppContextValue | null>(null);

export const AppProvider: React.FC<{ children: React.ReactNode }> = ({ children }) => {
  const [content, setContent] = useState<ContentBundle>(() => loadContentBundle());
  const [settings, setSettings] = useState<AppSettings>(() => loadSettings());
  const [pinnedItems, setPinnedItems] = useState<string[]>(() => loadPinnedItems());
  const [summaryTick, setSummaryTick] = useState(0);
  const [accountStats, setAccountStats] = useState<{
    today_reviews: number;
    streak_days: number;
    recent_days: Array<{ study_date: string; reviews_count: number }>;
  } | null>(null);
  const [googleClientId, setGoogleClientId] = useState<string | null>(
    () => (import.meta.env.VITE_GOOGLE_CLIENT_ID as string | undefined) || null
  );

  useEffect(() => {
    let active = true;
    apiClient
      .fetchAuthProviders(DEFAULT_API_URL)
      .then((res) => {
        if (active && res.google_enabled && res.google_client_id) {
          setGoogleClientId(res.google_client_id);
        }
      })
      .catch(() => {});
    return () => {
      active = false;
    };
  }, []);

  useEffect(() => {
    let active = true;
    const restoreSession = async () => {
      try {
        const current =
          settings.token && settings.token !== 'session'
            ? await apiClient.exchangeSession(DEFAULT_API_URL, settings.token)
            : await apiClient.sessionMe(DEFAULT_API_URL);
        if (!active) return;
        const next = {
          ...settings,
          token: 'session',
          user: current.user,
          dailyGoal: current.user.daily_goal,
        };
        saveSettings(next);
        setSettings(next);
        try {
          setAccountStats(await apiClient.fetchSrsStats(DEFAULT_API_URL, 'session', formatLocalDate(new Date())));
        } catch {}
      } catch {
        if (!active) return;
        setAccountStats(null);
        setSettings((prev) => {
          const next = { ...prev, token: null, user: null, lastSyncedAt: null };
          saveSettings(next);
          return next;
        });
      }
    };
    void restoreSession();
    return () => {
      active = false;
    };
    // Restore once from the browser's session cookie or migrate a prior bearer token.
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, []);

  const togglePin = useCallback((pinId: string) => {
    setPinnedItems((prev) => {
      const next = prev.includes(pinId)
        ? prev.filter((id) => id !== pinId)
        : [...prev, pinId];
      savePinnedItems(next);
      return next;
    });
  }, []);

  const refreshSummary = useCallback(() => {
    setSummaryTick((t) => t + 1);
  }, []);

  const activeLevel = settings.preferredLevel ?? 'N5';

  const levelStats = useMemo(() => computeLevelStats(content), [content]);

  const summary = useMemo(() => {
    void summaryTick;
    const localSummary = computeDashboardSummary(content, activeLevel);
    if (!accountStats) return localSummary;
    return {
      ...localSummary,
      todayReviews: accountStats.today_reviews,
      streakDays: accountStats.streak_days,
      recentDailyReviews: Object.fromEntries(
        accountStats.recent_days.map((day) => [day.study_date, day.reviews_count])
      ),
    };
  }, [accountStats, activeLevel, content, summaryTick]);

  const updateSettings = useCallback((patch: Partial<AppSettings>) => {
    setSettings((prev) => {
      const next = { ...prev, ...patch };
      saveSettings(next);
      if ((patch.dailyGoal || patch.preferredLevel) && next.token) {
        void apiClient
          .updateProfile(DEFAULT_API_URL, next.token, {
            ...(patch.dailyGoal ? { daily_goal: patch.dailyGoal } : {}),
            ...(patch.preferredLevel ? { preferred_level: patch.preferredLevel } : {}),
          })
          .catch(() => {});
      }
      return next;
    });
  }, []);

  const setActiveLevel = useCallback(
    (level: JlptLevel) => {
      updateSettings({ preferredLevel: normalizeJlptLevel(level) });
    },
    [updateSettings]
  );

  const runSyncWithAuth = useCallback(
    async (token: string, since: string | null) => {
      const payload = buildPendingSyncPayload(since);
      let res: Awaited<ReturnType<typeof apiClient.syncSrs>>;
      try {
        res = await (async () => {
          const batchCount = Math.max(
            1,
            Math.ceil(payload.cards.length / 200),
            Math.ceil(payload.review_logs.length / 300),
            Math.ceil(payload.daily_stats.length / 90)
          );
          const totals = { cards: 0, review_logs: 0, daily_stats: 0 };
          let lastResponse: Awaited<ReturnType<typeof apiClient.syncSrs>> | null = null;

          for (let index = 0; index < batchCount; index += 1) {
            const batch = {
              ...(payload.since ? { since: payload.since } : {}),
              cards: payload.cards.slice(index * 200, (index + 1) * 200),
              review_logs: payload.review_logs.slice(index * 300, (index + 1) * 300),
              daily_stats: payload.daily_stats.slice(index * 90, (index + 1) * 90),
              ...(index === 0 ? { bonus_xp: loadBonusXp() } : {}),
            };
            lastResponse = await apiClient.syncSrs(DEFAULT_API_URL, token, batch);
            if (typeof lastResponse.bonus_xp === 'number') {
              setBonusXpMax(lastResponse.bonus_xp);
            }
            totals.cards += lastResponse.accepted.cards;
            totals.review_logs += lastResponse.accepted.review_logs;
            totals.daily_stats += lastResponse.accepted.daily_stats;
          }

          if (!lastResponse) throw new Error('Không nhận được phản hồi đồng bộ.');
          return { ...lastResponse, accepted: totals };
        })();
      } catch (error) {
        if (error instanceof ApiError && error.statusCode === 401) {
          setSettings((prev) => {
            const next = { ...prev, token: null, user: null, lastSyncedAt: null };
            saveSettings(next);
            return next;
          });
          setAccountStats(null);
          throw new Error('Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại.');
        }
        throw error;
      }
      applyServerSyncResponse(res, payload);
      setSettings((prev) => {
        const next = { ...prev, lastSyncedAt: res.server_time };
        saveSettings(next);
        return next;
      });
      try {
        const resStats = await apiClient.fetchSrsStats(DEFAULT_API_URL, token, formatLocalDate(new Date()));
      if (typeof resStats.bonus_xp === 'number') {
        setBonusXpMax(resStats.bonus_xp);
      }
      setAccountStats(resStats);
      } catch {}
      refreshSummary();
      return `Đã đồng bộ ${res.accepted.cards} thẻ, ${res.accepted.review_logs} lượt ôn.`;
    },
    [refreshSummary]
  );

  const login = useCallback(
    async (email: string, password: string) => {
      const res = await apiClient.login(DEFAULT_API_URL, { email, password });
      const nextSettings: AppSettings = {
        ...settings,
        token: 'session',
        user: res.user,
        dailyGoal: res.user.daily_goal,
      };
      saveSettings(nextSettings);
      setSettings(nextSettings);
      return await runSyncWithAuth('session', nextSettings.lastSyncedAt);
    },
    [settings, runSyncWithAuth]
  );

  const register = useCallback(
    async (name: string, email: string, password: string) => {
      const res = await apiClient.register(DEFAULT_API_URL, {
        name,
        email,
        password,
        daily_goal: settings.dailyGoal,
      });
      const nextSettings: AppSettings = {
        ...settings,
        token: 'session',
        user: res.user,
        dailyGoal: res.user.daily_goal,
      };
      saveSettings(nextSettings);
      setSettings(nextSettings);
      return await runSyncWithAuth('session', null);
    },
    [settings, runSyncWithAuth]
  );

  const googleLogin = useCallback(
    async (idToken: string) => {
      const res = await apiClient.googleLogin(DEFAULT_API_URL, idToken);
      const nextSettings: AppSettings = {
        ...settings,
        token: 'session',
        user: res.user,
        dailyGoal: res.user.daily_goal,
      };
      saveSettings(nextSettings);
      setSettings(nextSettings);
      return await runSyncWithAuth('session', nextSettings.lastSyncedAt);
    },
    [settings, runSyncWithAuth]
  );

  const logout = useCallback(async () => {
    if (settings.token) {
      await apiClient.logout(DEFAULT_API_URL, settings.token).catch(() => {});
    }
    const next: AppSettings = {
      ...settings,
      token: null,
      user: null,
      lastSyncedAt: null,
    };
    saveSettings(next);
    setSettings(next);
    setAccountStats(null);
  }, [settings]);

  const syncNow = useCallback(async () => {
    if (!settings.token) {
      throw new Error('Vui lòng đăng nhập tài khoản trước khi đồng bộ.');
    }
    return await runSyncWithAuth(settings.token, settings.lastSyncedAt);
  }, [settings, runSyncWithAuth]);

  const sendVerification = useCallback(async () => {
    if (!settings.token) throw new Error('Vui lòng đăng nhập trước.');
    const response = await apiClient.sendVerificationLink(DEFAULT_API_URL, settings.token);
    return response.message;
  }, [settings.token]);

  const deleteAccount = useCallback(async () => {
    if (!settings.token) throw new Error('Vui lòng đăng nhập trước.');
    await apiClient.deleteAccount(DEFAULT_API_URL, settings.token);
    const next: AppSettings = { ...settings, token: null, user: null, lastSyncedAt: null };
    saveSettings(next);
    setSettings(next);
    setAccountStats(null);
  }, [settings]);

  const refreshContentFromServer = useCallback(async (level?: JlptLevel) => {
    const bundle = await apiClient.fetchContentBundle(DEFAULT_API_URL, level);
    const current = loadContentBundle();
    const next: ContentBundle = level
      ? {
          kanas: bundle.kanas.length > 0 ? bundle.kanas : current.kanas,
          kanjis: mergeItemsById(current.kanjis, bundle.kanjis),
          vocabularies: mergeItemsById(current.vocabularies, bundle.vocabularies),
          grammars: mergeItemsById(current.grammars, bundle.grammars),
          dialogues: mergeItemsById(current.dialogues, bundle.dialogues ?? []),
        }
      : {
          kanas: bundle.kanas.length > 0 ? bundle.kanas : current.kanas,
          kanjis: bundle.kanjis,
          vocabularies: bundle.vocabularies,
          grammars: bundle.grammars,
          dialogues: (bundle.dialogues && bundle.dialogues.length > 0) ? bundle.dialogues : current.dialogues,
        };
    saveContentBundle(next);
    setContent(next);
    refreshSummary();
    return level
      ? `Đã cập nhật gói JLPT ${level} mới nhất từ máy chủ.`
      : 'Đã cập nhật dữ liệu bài học mới nhất.';
  }, [refreshSummary]);

  const resetProgress = useCallback(() => {
    resetAllLocalProgress();
    refreshSummary();
  }, [refreshSummary]);

  return (
    <AppContext.Provider
      value={{
        content,
        settings,
        activeLevel,
        setActiveLevel,
        levelStats,
        summary,
        pinnedItems,
        togglePin,
        googleClientId,
        refreshSummary,
        updateSettings,
        login,
        register,
        googleLogin,
        logout,
        sendVerification,
        deleteAccount,
        syncNow,
        refreshContentFromServer,
        resetProgress,
      }}
    >
      {children}
    </AppContext.Provider>
  );
};

export function useApp(): AppContextValue {
  const ctx = useContext(AppContext);
  if (!ctx) throw new Error('useApp must be used within AppProvider');
  return ctx;
}
