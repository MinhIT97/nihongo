import { createContext, useContext } from 'react';
import type { JlptLevel } from '../lib/jlptLevels';
import type {
  AppSettings,
  ContentBundle,
  DashboardSummary,
  LevelContentStats,
} from '../lib/store';

export interface AppContextValue {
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

export const AppContext = createContext<AppContextValue | null>(null);

export function useApp(): AppContextValue {
  const ctx = useContext(AppContext);
  if (!ctx) throw new Error('useApp must be used within AppProvider');
  return ctx;
}
