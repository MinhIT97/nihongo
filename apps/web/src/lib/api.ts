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
  fieldErrors: Record<string, string>;
  constructor(message: string, statusCode?: number, fieldErrors: Record<string, string> = {}) {
    super(message);
    this.name = 'ApiError';
    this.statusCode = statusCode;
    this.fieldErrors = fieldErrors;
  }
}

export function toErrorMessage(err: unknown, fallback = 'Đã xảy ra lỗi. Vui lòng thử lại.'): string {
  if (err instanceof Error && err.message.trim()) return err.message.trim();
  if (typeof err === 'string' && err.trim()) return err.trim();
  return fallback;
}

function buildUrl(baseUrl: string, path: string): string {
  const cleaned = baseUrl.trim().replace(/\/+$/, '');
  return cleaned ? `${cleaned}${path}` : path;
}

function statusFallbackMessage(status: number): string {
  if (status === 401) return 'Phiên đăng nhập không hợp lệ hoặc đã hết hạn.';
  if (status === 403) return 'Bạn không có quyền thực hiện thao tác này.';
  if (status === 404) return 'Không tìm thấy dữ liệu yêu cầu.';
  if (status === 413) return 'Dữ liệu gửi lên quá lớn.';
  if (status === 429) return 'Bạn thao tác quá nhanh. Vui lòng đợi ít phút rồi thử lại.';
  if (status === 502 || status === 503 || status === 504) {
    return 'Máy chủ đang tạm bận hoặc bảo trì. Vui lòng thử lại sau.';
  }
  return `Lỗi máy chủ (${status}). Vui lòng thử lại.`;
}

async function fetchWithTimeout(
  input: string,
  init: RequestInit,
  timeoutMs: number
): Promise<Response> {
  const controller = new AbortController();
  const timer = window.setTimeout(() => controller.abort(), timeoutMs);
  try {
    return await fetch(input, { ...init, signal: controller.signal });
  } catch (err) {
    if (err instanceof DOMException && err.name === 'AbortError') {
      throw new ApiError('Kết nối quá hạn. Vui lòng kiểm tra mạng và thử lại.');
    }
    throw new ApiError('Không thể kết nối đến máy chủ. Vui lòng kiểm tra kết nối mạng.');
  } finally {
    window.clearTimeout(timer);
  }
}

async function requestJson<T>(
  baseUrl: string,
  path: string,
  options: RequestInit & { token?: string; timeoutMs?: number } = {}
): Promise<T> {
  const { token, headers, timeoutMs = 12000, ...rest } = options;
  const xsrfCookie = document.cookie
    .split('; ')
    .find((cookie) => cookie.startsWith('XSRF-TOKEN='))
    ?.slice('XSRF-TOKEN='.length);
  const res = await fetchWithTimeout(
    buildUrl(baseUrl, path),
    {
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
    },
    timeoutMs
  );

  const data = await res.json().catch(() => ({}));
  if (!res.ok) {
    const fieldErrors: Record<string, string> = {};
    if (data?.errors && typeof data.errors === 'object') {
      for (const [key, value] of Object.entries(data.errors as Record<string, unknown>)) {
        if (Array.isArray(value) && value.length > 0 && value[0] != null) {
          fieldErrors[key] = String(value[0]);
        } else if (typeof value === 'string' && value.trim()) {
          fieldErrors[key] = value.trim();
        }
      }
    }

    const firstFieldMsg = Object.values(fieldErrors)[0];
    let msg = firstFieldMsg || statusFallbackMessage(res.status);
    if (!firstFieldMsg && typeof data?.message === 'string' && data.message.trim()) {
      msg = data.message.trim();
    }
    throw new ApiError(msg, res.status, fieldErrors);
  }

  return data as T;
}

async function initializeCsrf(baseUrl: string): Promise<void> {
  await fetchWithTimeout(
    buildUrl(baseUrl, '/sanctum/csrf-cookie'),
    {
      credentials: 'include',
      headers: { Accept: 'application/json' },
    },
    8000
  );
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
