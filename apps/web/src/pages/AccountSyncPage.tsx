import React, { useState } from 'react';
import { Cloud, Download, LogOut, RefreshCw, RotateCcw, Trash2, UserCheck } from 'lucide-react';
import { GoogleSignInButton } from '../components/GoogleSignInButton';
import { useApp } from '../context/AppContext';
import { JLPT_LEVELS } from '../lib/jlptLevels';
import { apiClient, DEFAULT_API_URL } from '../lib/api';

export const AccountSyncPage: React.FC = () => {
  const {
    settings,
    activeLevel,
    setActiveLevel,
    summary,
    googleClientId,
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
  } = useApp();

  const [isRegister, setIsRegister] = useState(false);
  const [name, setName] = useState('');
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [busy, setBusy] = useState(false);
  const [notice, setNotice] = useState<{ type: 'ok' | 'err'; text: string } | null>(null);

  const showNotice = (type: 'ok' | 'err', text: string) => setNotice({ type, text });

  const handleAuth = async (e: React.FormEvent) => {
    e.preventDefault();
    setBusy(true);
    try {
      const msg = isRegister ? await register(name, email, password) : await login(email, password);
      showNotice('ok', msg);
    } catch (err) {
      showNotice('err', err instanceof Error ? err.message : String(err));
    } finally {
      setBusy(false);
    }
  };

  const handleGoogleToken = async (idToken: string) => {
    setBusy(true);
    try {
      const msg = await googleLogin(idToken);
      showNotice('ok', msg);
    } catch (err) {
      showNotice('err', err instanceof Error ? err.message : String(err));
    } finally {
      setBusy(false);
    }
  };

  return (
    <div className="mx-auto max-w-3xl space-y-5">
      <div>
        <h1 className="text-2xl font-black text-[#14213D]">Tài khoản & Đồng bộ</h1>
        <p className="text-sm text-[#647084]">
          Đăng nhập để sao lưu tiến độ học tập và đồng bộ liền mạch trên mọi thiết bị.
        </p>
      </div>

      {notice && (
        <div
          className={`rounded-2xl border px-4 py-3 text-sm font-bold ${
            notice.type === 'ok'
              ? 'border-[#237A57]/30 bg-[#237A57]/12 text-[#237A57]'
              : 'border-[#D94E41]/30 bg-[#D94E41]/12 text-[#D94E41]'
          }`}
        >
          {notice.text}
        </div>
      )}

      {/* Auth / Sync Card */}
      {settings.token && settings.user ? (
        <div className="rounded-3xl border border-[#EAE3D5] bg-white p-6 shadow-xs">
          <div className="flex flex-wrap items-center justify-between gap-4">
            <div className="flex items-center gap-3.5">
              {settings.user.avatar_url ? (
                <img
                  src={settings.user.avatar_url}
                  alt={settings.user.name}
                  className="h-12 w-12 rounded-full object-cover"
                />
              ) : (
                <div className="flex h-12 w-12 items-center justify-center rounded-full bg-[#14213D] text-white">
                  <UserCheck className="h-5 w-5" />
                </div>
              )}
              <div>
                <div className="text-base font-black text-[#14213D]">{settings.user.name}</div>
                <div className="text-xs text-[#647084]">{settings.user.email}</div>
              </div>
            </div>
            <span className="rounded-full bg-[#237A57]/12 px-3 py-1 text-xs font-extrabold text-[#237A57]">
              Đã kết nối • {summary.unsyncedChanges} thay đổi chờ đồng bộ
            </span>
          </div>

          {settings.lastSyncedAt && (
            <div className="mt-3 text-xs text-[#647084]">
              Đồng bộ gần nhất: {new Date(settings.lastSyncedAt).toLocaleString('vi-VN')}
            </div>
          )}

          {!settings.user.email_verified && (
            <div className="mt-3 flex flex-wrap items-center gap-3 rounded-xl bg-amber-50 p-3 text-sm text-amber-900">
              <span>Email chưa được xác minh.</span>
              <button
                disabled={busy}
                onClick={async () => {
                  setBusy(true);
                  try { showNotice('ok', await sendVerification()); }
                  catch (err) { showNotice('err', String(err)); }
                  finally { setBusy(false); }
                }}
                className="font-bold underline"
              >Gửi lại liên kết</button>
            </div>
          )}

          <div className="mt-5 flex flex-wrap gap-3">
            <button
              disabled={busy}
              onClick={async () => {
                setBusy(true);
                try {
                  const msg = await syncNow();
                  showNotice('ok', msg);
                } catch (err) {
                  showNotice('err', String(err));
                } finally {
                  setBusy(false);
                }
              }}
              className="inline-flex cursor-pointer items-center gap-2 rounded-2xl bg-[#D94E41] px-5 py-2.5 text-sm font-extrabold text-white"
            >
              <RefreshCw className={`h-4 w-4 ${busy ? 'animate-spin' : ''}`} /> Đồng bộ ngay
            </button>
            <button
              disabled={busy}
              onClick={async () => {
                setBusy(true);
                try {
                  const msg = await refreshContentFromServer();
                  showNotice('ok', msg);
                } catch (err) {
                  showNotice('err', String(err));
                } finally {
                  setBusy(false);
                }
              }}
              className="inline-flex cursor-pointer items-center gap-2 rounded-2xl border border-[#EAE3D5] px-4 py-2.5 text-sm font-bold text-[#14213D]"
            >
              <Download className="h-4 w-4" /> Cập nhật bài học
            </button>
            <button
              disabled={busy}
              onClick={logout}
              className="inline-flex cursor-pointer items-center gap-2 rounded-2xl border border-[#EAE3D5] px-4 py-2.5 text-sm font-bold text-[#647084]"
            >
              <LogOut className="h-4 w-4" /> Đăng xuất
            </button>
          </div>
        </div>
      ) : (
        <div className="rounded-3xl border border-[#EAE3D5] bg-white p-6 shadow-xs">
          {googleClientId && (
            <div className="mb-5">
              <GoogleSignInButton clientId={googleClientId} onToken={handleGoogleToken} />
              <div className="my-4 flex items-center gap-3 text-xs font-semibold text-[#647084]">
                <div className="h-px flex-1 bg-[#EAE3D5]" />
                <span>hoặc dùng email</span>
                <div className="h-px flex-1 bg-[#EAE3D5]" />
              </div>
            </div>
          )}

          <form onSubmit={handleAuth}>
            <div className="mb-4 inline-flex rounded-2xl border border-[#EAE3D5] bg-[#F6F3EC] p-1">
              {[
                { val: false, label: 'Đăng nhập' },
                { val: true, label: 'Đăng ký' },
              ].map((t) => (
                <button
                  type="button"
                  key={String(t.val)}
                  onClick={() => setIsRegister(t.val)}
                  className={`cursor-pointer rounded-xl px-5 py-2 text-sm font-bold ${
                    isRegister === t.val ? 'bg-[#14213D] text-white' : 'text-[#647084]'
                  }`}
                >
                  {t.label}
                </button>
              ))}
            </div>

            <div className="space-y-3">
              {isRegister && (
                <input
                  required
                  value={name}
                  onChange={(e) => setName(e.target.value)}
                  placeholder="Họ tên"
                  className="w-full rounded-2xl border border-[#EAE3D5] px-4 py-3 text-sm outline-none focus:border-[#14213D]"
                />
              )}
              <input
                required
                type="email"
                value={email}
                onChange={(e) => setEmail(e.target.value)}
                placeholder="Email"
                className="w-full rounded-2xl border border-[#EAE3D5] px-4 py-3 text-sm outline-none focus:border-[#14213D]"
              />
              <input
                required
                type="password"
                value={password}
                onChange={(e) => setPassword(e.target.value)}
                placeholder="Mật khẩu"
                className="w-full rounded-2xl border border-[#EAE3D5] px-4 py-3 text-sm outline-none focus:border-[#14213D]"
              />
            </div>

            <div className="mt-4">
              <button
                disabled={busy}
                type="submit"
                className="inline-flex cursor-pointer items-center gap-2 rounded-2xl bg-[#D94E41] px-6 py-3 text-sm font-extrabold text-white"
              >
                <Cloud className="h-4 w-4" /> {isRegister ? 'Tạo tài khoản' : 'Đăng nhập'}
              </button>
            </div>
            {!isRegister && (
              <button
                type="button"
                disabled={busy}
                onClick={async () => {
                  if (!email) { showNotice('err', 'Nhập email trước khi yêu cầu đặt lại mật khẩu.'); return; }
                  setBusy(true);
                  try {
                    const result = await apiClient.sendPasswordResetLink(DEFAULT_API_URL, email);
                    showNotice('ok', result.message);
                  } catch (err) { showNotice('err', String(err)); }
                  finally { setBusy(false); }
                }}
                className="mt-3 block text-sm font-bold text-[#D94E41] underline"
              >Quên mật khẩu?</button>
            )}
          </form>
        </div>
      )}

      {settings.token && settings.user && (
        <div className="flex flex-wrap gap-3 rounded-3xl border border-[#EAE3D5] bg-white p-5">
          <button
            disabled={busy}
            onClick={async () => {
              setBusy(true);
              try {
                const data = await apiClient.exportAccount(DEFAULT_API_URL, settings.token!);
                const url = URL.createObjectURL(new Blob([JSON.stringify(data, null, 2)], { type: 'application/json' }));
                const link = document.createElement('a');
                link.href = url;
                link.download = 'nihongo-flow-data.json';
                link.click();
                URL.revokeObjectURL(url);
                showNotice('ok', 'Đã tải bản sao dữ liệu tài khoản.');
              } catch (err) { showNotice('err', String(err)); }
              finally { setBusy(false); }
            }}
            className="inline-flex items-center gap-2 rounded-xl border border-[#EAE3D5] px-4 py-2 text-sm font-bold"
          ><Download className="h-4 w-4" /> Xuất dữ liệu</button>
          <button
            disabled={busy}
            onClick={async () => {
              if (!window.confirm('Xóa tài khoản và toàn bộ tiến độ đã đồng bộ? Thao tác này không thể hoàn tác.')) return;
              setBusy(true);
              try { await deleteAccount(); showNotice('ok', 'Tài khoản đã được xóa.'); }
              catch (err) { showNotice('err', String(err)); }
              finally { setBusy(false); }
            }}
            className="inline-flex items-center gap-2 rounded-xl border border-red-200 px-4 py-2 text-sm font-bold text-red-700"
          ><Trash2 className="h-4 w-4" /> Xóa tài khoản</button>
        </div>
      )}

      {/* Study Preferences */}
      <div className="space-y-4 rounded-3xl border border-[#EAE3D5] bg-white p-6 shadow-xs">
        <h2 className="text-base font-extrabold text-[#14213D]">Cài đặt học tập</h2>

        <div>
          <div className="mb-2 flex items-center justify-between text-sm">
            <span className="font-semibold">Cấp độ JLPT đang học</span>
            <span className="rounded-full bg-[#D94E41]/12 px-3 py-0.5 text-xs font-extrabold text-[#D94E41]">
              {activeLevel}
            </span>
          </div>
          <div className="grid grid-cols-5 gap-2">
            {JLPT_LEVELS.map((lvl) => (
              <button
                key={lvl.code}
                type="button"
                onClick={() => setActiveLevel(lvl.code)}
                className={`cursor-pointer rounded-xl border py-2 text-xs font-extrabold transition ${
                  activeLevel === lvl.code
                    ? 'border-[#14213D] bg-[#14213D] text-white'
                    : 'border-[#EAE3D5] bg-[#FAF8F3] text-[#14213D]'
                }`}
              >
                {lvl.code}
              </button>
            ))}
          </div>
        </div>

        <div>
          <div className="mb-1 flex items-center justify-between text-sm">
            <span className="font-semibold">Mục tiêu mỗi ngày</span>
            <span className="rounded-full bg-[#14213D]/10 px-3 py-0.5 text-xs font-extrabold text-[#14213D]">
              {settings.dailyGoal} thẻ
            </span>
          </div>
          <input
            type="range"
            min={5}
            max={60}
            step={5}
            value={settings.dailyGoal}
            onChange={(e) => updateSettings({ dailyGoal: Number(e.target.value) })}
            className="w-full accent-[#D94E41]"
          />
        </div>

        <label className="flex cursor-pointer items-center justify-between text-sm font-semibold">
          <span>Hiện Furigana (cách đọc)</span>
          <input
            type="checkbox"
            checked={settings.showFurigana}
            onChange={(e) => updateSettings({ showFurigana: e.target.checked })}
            className="h-4 w-4 accent-[#D94E41]"
          />
        </label>

        <label className="flex cursor-pointer items-center justify-between text-sm font-semibold">
          <span>Hiện Romaji</span>
          <input
            type="checkbox"
            checked={settings.showRomaji}
            onChange={(e) => updateSettings({ showRomaji: e.target.checked })}
            className="h-4 w-4 accent-[#D94E41]"
          />
        </label>

        <div className="border-t border-[#EAE3D5] pt-3">
          <button
            onClick={() => {
              resetProgress();
              showNotice('ok', 'Đã đặt lại tiến độ học trên thiết bị.');
            }}
            className="inline-flex cursor-pointer items-center gap-1.5 text-xs font-bold text-[#D94E41] hover:underline"
          >
            <RotateCcw className="h-3.5 w-3.5" /> Đặt lại tiến độ học trên thiết bị
          </button>
        </div>

        <div className="flex flex-wrap items-center gap-x-4 gap-y-1 border-t border-[#EAE3D5] pt-3 text-xs font-semibold text-[#647084]">
          <a href="/privacy" className="hover:text-[#14213D] hover:underline">
            Chính sách quyền riêng tư
          </a>
          <a href="/delete-account" className="hover:text-[#14213D] hover:underline">
            Hướng dẫn xóa tài khoản
          </a>
        </div>
      </div>
    </div>
  );
};
