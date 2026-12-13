import React, { useState } from 'react';
import { apiClient, DEFAULT_API_URL } from '../lib/api';

export const PasswordResetPage: React.FC = () => {
  const [password, setPassword] = useState('');
  const [confirmation, setConfirmation] = useState('');
  const [busy, setBusy] = useState(false);
  const [message, setMessage] = useState('');
  const token = decodeURIComponent(window.location.pathname.split('/').filter(Boolean).at(-1) ?? '');
  const email = new URLSearchParams(window.location.search).get('email') ?? '';

  const submit = async (event: React.FormEvent) => {
    event.preventDefault();
    setBusy(true);
    try {
      const result = await apiClient.resetPassword(DEFAULT_API_URL, {
        token,
        email,
        password,
        password_confirmation: confirmation,
      });
      setMessage(result.message);
    } catch (error) {
      setMessage(error instanceof Error ? error.message : String(error));
    } finally {
      setBusy(false);
    }
  };

  return (
    <main className="flex min-h-screen items-center justify-center bg-[#F6F3EC] p-5 text-[#14213D]">
      <form onSubmit={submit} className="w-full max-w-md space-y-4 rounded-3xl bg-white p-7 shadow-lg">
        <h1 className="text-xl font-black">Đặt lại mật khẩu</h1>
        <p className="text-sm text-[#647084]">Tài khoản: {email || 'Không tìm thấy email trong liên kết.'}</p>
        <input required minLength={8} type="password" value={password} onChange={(event) => setPassword(event.target.value)}
          placeholder="Mật khẩu mới (ít nhất 8 ký tự)" className="w-full rounded-xl border p-3" />
        <input required minLength={8} type="password" value={confirmation} onChange={(event) => setConfirmation(event.target.value)}
          placeholder="Nhập lại mật khẩu" className="w-full rounded-xl border p-3" />
        {message && <p className="text-sm">{message}</p>}
        <button disabled={busy || !email || !token} className="w-full rounded-xl bg-[#D94E41] p-3 font-bold text-white">
          {busy ? 'Đang cập nhật…' : 'Cập nhật mật khẩu'}
        </button>
        <a href="/" className="block text-center text-sm font-bold underline">Quay lại Nihongo Flow</a>
      </form>
    </main>
  );
};
