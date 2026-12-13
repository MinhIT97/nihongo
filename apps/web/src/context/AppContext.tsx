import React, { createContext, useCallback, useContext, useMemo, useState } from 'react';
import { apiClient, DEFAULT_API_URL } from '../lib/api';
import {
  applyServerSyncResponse,
  buildPendingSyncPayload,
  computeDashboardSummary,
  loadContentBundle,
  loadSettings,
  resetAllLocalProgress,
  saveContentBundle,
  saveSettings,
  type AppSettings,
  type ContentBundle,
  type DashboardSummary,
} from '../lib/store';

interface AppContextValue {
  content: ContentBundle;
  settings: AppSettings;
  summary: DashboardSummary;
  refreshSummary: () => void;
  updateSettings: (patch: Partial<AppSettings>) => void;
  login: (email: string, password: string) => Promise<string>;
  register: (name: string, email: string, password: string) => Promise<string>;
  logout: () => Promise<void>;
  syncNow: () => Promise<string>;
  refreshContentFromServer: () => Promise<string>;
  resetProgress: () => void;
}

const AppContext = createContext<AppContextValue | null>(null);

export const AppProvider: React.FC<{ children: React.ReactNode }> = ({ children }) => {
  const [content, setContent] = useState<ContentBundle>(() => loadContentBundle());
  const [settings, setSettings] = useState<AppSettings>(() => loadSettings());
  const [summaryTick, setSummaryTick] = useState(0);

  const refreshSummary = useCallback(() => {
    setSummaryTick((t) => t + 1);
  }, []);

  const summary = useMemo(() => {
    void summaryTick;
    return computeDashboardSummary(content);
  }, [content, summaryTick]);

  const updateSettings = useCallback((patch: Partial<AppSettings>) => {
    setSettings((prev) => {
      const next = { ...prev, ...patch };
      saveSettings(next);
      if (patch.dailyGoal && next.token) {
        void apiClient
          .updateProfile(DEFAULT_API_URL, next.token, { daily_goal: patch.dailyGoal })
          .catch(() => {});
      }
      return next;
    });
  }, []);

  const runSyncWithAuth = useCallback(
    async (token: string, since: string | null) => {
      const payload = buildPendingSyncPayload(since);
      const res = await apiClient.syncSrs(DEFAULT_API_URL, token, payload);
      applyServerSyncResponse(res);
      setSettings((prev) => {
        const next = { ...prev, lastSyncedAt: res.server_time };
        saveSettings(next);
        return next;
      });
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
        token: res.token,
        user: res.user,
        dailyGoal: res.user.daily_goal,
      };
      saveSettings(nextSettings);
      setSettings(nextSettings);
      return await runSyncWithAuth(res.token, nextSettings.lastSyncedAt);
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
        token: res.token,
        user: res.user,
        dailyGoal: res.user.daily_goal,
      };
      saveSettings(nextSettings);
      setSettings(nextSettings);
      return await runSyncWithAuth(res.token, null);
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
  }, [settings]);

  const syncNow = useCallback(async () => {
    if (!settings.token) {
      throw new Error('Vui lòng đăng nhập tài khoản trước khi đồng bộ.');
    }
    return await runSyncWithAuth(settings.token, settings.lastSyncedAt);
  }, [settings, runSyncWithAuth]);

  const refreshContentFromServer = useCallback(async () => {
    const bundle = await apiClient.fetchContentBundle(DEFAULT_API_URL);
    const next: ContentBundle = {
      kanas: bundle.kanas,
      kanjis: bundle.kanjis,
      vocabularies: bundle.vocabularies,
      grammars: bundle.grammars,
    };
    saveContentBundle(next);
    setContent(next);
    refreshSummary();
    return 'Đã cập nhật dữ liệu bài học mới nhất.';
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
        summary,
        refreshSummary,
        updateSettings,
        login,
        register,
        logout,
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
