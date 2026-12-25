import React, { useState } from 'react';
import { ApiError, apiClient, DEFAULT_API_URL, toErrorMessage } from '../lib/api';
import { normalizeEmail, validatePasswordResetForm, type FieldErrors } from '../lib/validation';

export const PasswordResetPage: React.FC = () => {
  const [password, setPassword] = useState('');
  const [confirmation, setConfirmation] = useState('');
  const [busy, setBusy] = useState(false);
  const [fieldErrors, setFieldErrors] = useState<FieldErrors>({});
  const [notice, setNotice] = useState<{ type: 'ok' | 'err'; text: string } | null>(null);
  const token = decodeURIComponent(window.location.pathname.split('/').filter(Boolean).at(-1) ?? '');
  const email = normalizeEmail(new URLSearchParams(window.location.search).get('email') ?? '');

  const submit = async (event: React.FormEvent) => {
    event.preventDefault();
    if (busy) return;
    const errors = validatePasswordResetForm({ email, token, password, confirmation });
    setFieldErrors(errors);
    const firstErr = errors.email ?? errors.password ?? errors.confirmation;
    if (firstErr) {
      setNotice({ type: 'err', text: firstErr });
      return;
    }

    setBusy(true);
    setNotice(null);
    try {
      const result = await apiClient.resetPassword(DEFAULT_API_URL, {
        token,
        email,
        password,
        password_confirmation: confirmation,
      });
      setPassword('');
      setConfirmation('');
      setFieldErrors({});
      setNotice({ type: 'ok', text: result.message });
    } catch (error) {
      if (error instanceof ApiError && Object.keys(error.fieldErrors).length > 0) {
        setFieldErrors({
          email: error.fieldErrors.email,
          password: error.fieldErrors.password,
        });
      }
      setNotice({ type: 'err', text: toErrorMessage(error) });
    } finally {
      setBusy(false);
    }
  };

  return (
    <main className="flex min-h-screen items-center justify-center bg-[#F6F3EC] p-5 text-[#14213D]">
      <form
        onSubmit={submit}
        noValidate
        className="w-full max-w-md space-y-4 rounded-3xl border border-[#EAE3D5] bg-white p-7 shadow-lg"
      >
        <h1 className="text-xl font-black">Đặt lại mật khẩu</h1>
        <p className="text-sm text-[#647084]">
          Tài khoản: {email || 'Không tìm thấy email trong liên kết.'}
        </p>

        <div>
          <input
            type="password"
            autoComplete="new-password"
            aria-invalid={Boolean(fieldErrors.password)}
            value={password}
            onChange={(event) => {
              setPassword(event.target.value);
              setFieldErrors((prev) => ({ ...prev, password: undefined }));
            }}
            placeholder="Mật khẩu mới (ít nhất 8 ký tự)"
            className={`w-full rounded-xl border p-3 text-sm outline-none transition ${
              fieldErrors.password
                ? 'border-[#D94E41] bg-[#D94E41]/5 focus:border-[#D94E41]'
                : 'border-[#EAE3D5] focus:border-[#14213D]'
            }`}
          />
          {fieldErrors.password && (
            <p className="mt-1 px-1 text-xs font-semibold text-[#D94E41]">{fieldErrors.password}</p>
          )}
        </div>

        <div>
          <input
            type="password"
            autoComplete="new-password"
            aria-invalid={Boolean(fieldErrors.confirmation)}
            value={confirmation}
            onChange={(event) => {
              setConfirmation(event.target.value);
              setFieldErrors((prev) => ({ ...prev, confirmation: undefined }));
            }}
            placeholder="Nhập lại mật khẩu"
            className={`w-full rounded-xl border p-3 text-sm outline-none transition ${
              fieldErrors.confirmation
                ? 'border-[#D94E41] bg-[#D94E41]/5 focus:border-[#D94E41]'
                : 'border-[#EAE3D5] focus:border-[#14213D]'
            }`}
          />
          {fieldErrors.confirmation && (
            <p className="mt-1 px-1 text-xs font-semibold text-[#D94E41]">
              {fieldErrors.confirmation}
            </p>
          )}
        </div>

        {notice && (
          <p
            className={`rounded-xl border px-3 py-2 text-sm font-semibold ${
              notice.type === 'ok'
                ? 'border-[#237A57]/30 bg-[#237A57]/12 text-[#237A57]'
                : 'border-[#D94E41]/30 bg-[#D94E41]/12 text-[#D94E41]'
            }`}
          >
            {notice.text}
          </p>
        )}

        <button
          disabled={busy || !email || !token}
          className="w-full cursor-pointer rounded-xl bg-[#D94E41] p-3 font-bold text-white disabled:opacity-60"
        >
          {busy ? 'Đang cập nhật…' : 'Cập nhật mật khẩu'}
        </button>
        <a href="/" className="block text-center text-sm font-bold underline">
          Quay lại Nihongo Flow
        </a>
      </form>
    </main>
  );
};
