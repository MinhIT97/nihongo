import type {
  AuthUser,
  DailyStatRecord,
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
  const res = await fetch(buildUrl(baseUrl, path), {
    ...rest,
    headers: {
      Accept: 'application/json',
      'Content-Type': 'application/json',
      ...(token ? { Authorization: `Bearer ${token}` } : {}),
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

export const apiClient = {
  async checkHealth(baseUrl: string): Promise<boolean> {
    const res = await requestJson<{ status: string }>(baseUrl, '/api/v1/health');
    return res.status === 'ok';
  },

  register(
    baseUrl: string,
    payload: { name: string; email: string; password: string; daily_goal?: number }
  ) {
    return requestJson<{ token: string; user: AuthUser }>(baseUrl, '/api/v1/auth/register', {
      method: 'POST',
      body: JSON.stringify({ ...payload, device_name: 'react-web' }),
    });
  },

  login(baseUrl: string, payload: { email: string; password: string }) {
    return requestJson<{ token: string; user: AuthUser }>(baseUrl, '/api/v1/auth/login', {
      method: 'POST',
      body: JSON.stringify({ ...payload, device_name: 'react-web' }),
    });
  },

  logout(baseUrl: string, token: string) {
    return requestJson<{ message: string }>(baseUrl, '/api/v1/auth/logout', {
      method: 'POST',
      token,
    });
  },

  updateProfile(baseUrl: string, token: string, payload: { daily_goal?: number }) {
    return requestJson<{ user: AuthUser }>(baseUrl, '/api/v1/auth/me', {
      method: 'PATCH',
      token,
      body: JSON.stringify(payload),
    });
  },

  fetchContentBundle(baseUrl: string) {
    return requestJson<{
      version: string;
      kanas: KanaItem[];
      kanjis: KanjiItem[];
      vocabularies: VocabItem[];
      grammars: GrammarItem[];
    }>(baseUrl, '/api/v1/content/bundle');
  },

  syncSrs(
    baseUrl: string,
    token: string,
    payload: {
      since?: string | null;
      cards: SrsCardRecord[];
      review_logs: ReviewLogRecord[];
      daily_stats: DailyStatRecord[];
    }
  ) {
    return requestJson<{
      server_time: string;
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
