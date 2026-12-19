import type {
  AuthUser,
  DailyStatRecord,
  DialogueItem,
  GrammarItem,
  KanaItem,
  KanjiItem,
  ReviewLogRecord,
  SrsCardRecord,
  VocabItem,
} from '../types/japanese';

export const DEFAULT_API_URL: string = import.meta.env.VITE_API_URL ?? '';

export class ApiError extends Error {
  statusCode?: number;
  constructor(message: string, statusCode?: number) {
    super(message);
    this.statusCode = statusCode;
  }
}

function buildUrl(baseUrl: string, path: string): string {
  const cleaned = baseUrl.trim().replace(/\/+$/, '');
  return cleaned ? `${cleaned}${path}` : path;
}

async function requestJson<T>(
  baseUrl: string,
  path: string,
  options: RequestInit & { token?: string } = {}
): Promise<T> {
  const { token, headers, ...rest } = options;
  const xsrfCookie = document.cookie
    .split('; ')
    .find((cookie) => cookie.startsWith('XSRF-TOKEN='))
    ?.slice('XSRF-TOKEN='.length);
  const res = await fetch(buildUrl(baseUrl, path), {
    ...rest,
    credentials: 'include',
    headers: {
      Accept: 'application/json',
      'Content-Type': 'application/json',
      ...(token && token !== 'session' ? { Authorization: `Bearer ${token}` } : {}),
      ...(xsrfCookie && rest.method && rest.method !== 'GET'
        ? { 'X-XSRF-TOKEN': decodeURIComponent(xsrfCookie) }
        : {}),
      ...(headers ?? {}),
    },
  });

  const data = await res.json().catch(() => ({}));
  if (!res.ok) {
    let msg = `Lỗi máy chủ (${res.status})`;
    if (typeof data?.message === 'string') {
      msg = data.message;
    } else if (data?.errors && typeof data.errors === 'object') {
      const first = Object.values(data.errors)[0];
      if (Array.isArray(first) && first.length > 0) {
        msg = String(first[0]);
      }
    }
    throw new ApiError(msg, res.status);
  }

  return data as T;
}

async function initializeCsrf(baseUrl: string): Promise<void> {
  await fetch(buildUrl(baseUrl, '/sanctum/csrf-cookie'), {
    credentials: 'include',
    headers: { Accept: 'application/json' },
  });
}

export const apiClient = {
  async checkHealth(baseUrl: string): Promise<boolean> {
    const res = await requestJson<{ status: string }>(baseUrl, '/api/v1/health');
    return res.status === 'ok';
  },

  fetchAuthProviders(baseUrl: string) {
    return requestJson<{ google_enabled: boolean; google_client_id: string | null }>(
      baseUrl,
      '/api/v1/auth/providers'
    );
  },

  googleLogin(baseUrl: string, idToken: string) {
    return initializeCsrf(baseUrl).then(() => requestJson<{ user: AuthUser }>(baseUrl, '/api/v1/auth/google', {
      method: 'POST',
      body: JSON.stringify({ id_token: idToken, session: true }),
    }));
  },

  register(
    baseUrl: string,
    payload: { name: string; email: string; password: string; daily_goal?: number }
  ) {
    return initializeCsrf(baseUrl).then(() => requestJson<{ user: AuthUser }>(baseUrl, '/api/v1/auth/register', {
      method: 'POST',
      body: JSON.stringify({ ...payload, session: true }),
    }));
  },

  login(baseUrl: string, payload: { email: string; password: string }) {
    return initializeCsrf(baseUrl).then(() => requestJson<{ user: AuthUser }>(baseUrl, '/api/v1/auth/login', {
      method: 'POST',
      body: JSON.stringify({ ...payload, session: true }),
    }));
  },

  sessionMe(baseUrl: string) {
    return requestJson<{ user: AuthUser }>(baseUrl, '/api/v1/auth/me');
  },

  sendPasswordResetLink(baseUrl: string, email: string) {
    return initializeCsrf(baseUrl).then(() => requestJson<{ message: string }>(baseUrl, '/api/v1/auth/password/email', {
      method: 'POST',
      body: JSON.stringify({ email }),
    }));
  },

  resetPassword(baseUrl: string, payload: { token: string; email: string; password: string; password_confirmation: string }) {
    return initializeCsrf(baseUrl).then(() => requestJson<{ message: string }>(baseUrl, '/api/v1/auth/password/reset', {
      method: 'POST',
      body: JSON.stringify(payload),
    }));
  },

  sendVerificationLink(baseUrl: string, token: string) {
    return requestJson<{ message: string }>(baseUrl, '/api/v1/auth/email/verification-notification', {
      method: 'POST',
      token,
    });
  },

  exportAccount(baseUrl: string, token: string) {
    return requestJson<Record<string, unknown>>(baseUrl, '/api/v1/auth/export', { token });
  },

  fetchSrsStats(baseUrl: string, token: string, today: string) {
    return requestJson<{
      today_reviews: number;
      streak_days: number;
      bonus_xp?: number;
      streak_freeze_count?: number;
      recent_days: Array<{ study_date: string; reviews_count: number }>;
    }>(baseUrl, `/api/v1/srs/stats?today=${encodeURIComponent(today)}`, { token });
  },

  deleteAccount(baseUrl: string, token: string) {
    return requestJson<{ message: string }>(baseUrl, '/api/v1/auth/me', {
      method: 'DELETE',
      token,
    });
  },

  exchangeSession(baseUrl: string, token: string) {
    return initializeCsrf(baseUrl).then(() => requestJson<{ user: AuthUser }>(baseUrl, '/api/v1/auth/session', {
      method: 'POST',
      token,
    }));
  },

  logout(baseUrl: string, token: string) {
    return requestJson<{ message: string }>(baseUrl, '/api/v1/auth/logout', {
      method: 'POST',
      token,
    });
  },

  updateProfile(
    baseUrl: string,
    token: string,
    payload: { daily_goal?: number; preferred_level?: string }
  ) {
    return requestJson<{ user: AuthUser }>(baseUrl, '/api/v1/auth/me', {
      method: 'PATCH',
      token,
      body: JSON.stringify(payload),
    });
  },

  fetchContentSummary(baseUrl: string) {
    return requestJson<{
      version: string;
      counts: Record<string, number>;
      levels: Record<
        string,
        {
          level: string;
          pack_version: string;
          vocabularies: number;
          kanjis: number;
          grammars: number;
          dialogues: number;
          is_ready: boolean;
        }
      >;
    }>(baseUrl, '/api/v1/content/summary');
  },

  fetchContentBundle(baseUrl: string, level?: string) {
    const query = level ? `?level=${encodeURIComponent(level)}` : '';
    return requestJson<{
      version: string;
      level?: string;
      kanas: KanaItem[];
      kanjis: KanjiItem[];
      vocabularies: VocabItem[];
      grammars: GrammarItem[];
      dialogues?: DialogueItem[];
    }>(baseUrl, `/api/v1/content/bundle${query}`);
  },

  syncSrs(
    baseUrl: string,
    token: string,
    payload: {
      since?: string | null;
      cards: SrsCardRecord[];
      review_logs: ReviewLogRecord[];
      daily_stats: DailyStatRecord[];
      bonus_xp?: number;
    }
  ) {
    return requestJson<{
      server_time: string;
      bonus_xp?: number;
      streak_freeze_count?: number;
      accepted: { cards: number; review_logs: number; daily_stats: number };
      cards: SrsCardRecord[];
      daily_stats: DailyStatRecord[];
    }>(baseUrl, '/api/v1/srs/sync', {
      method: 'POST',
      token,
      body: JSON.stringify(payload),
    });
  },
};
