import { describe, expect, it } from 'vitest';
import { normalizeEmail, validateAuthForm, validateEmail, validatePasswordResetForm } from './validation';

describe('validation helpers', () => {
  it('normalizes and validates email addresses with Vietnamese errors', () => {
    expect(normalizeEmail('  User@Example.COM  ')).toBe('user@example.com');
    expect(validateEmail('')).toBe('Vui lòng nhập địa chỉ email.');
    expect(validateEmail('invalid')).toBe('Địa chỉ email không đúng định dạng.');
    expect(validateEmail('user@example.com')).toBeUndefined();
  });

  it('validates register and login forms accurately', () => {
    const regErrors = validateAuthForm({
      isRegister: true,
      name: 'A',
      email: 'bad',
      password: '123',
    });
    expect(regErrors.name).toBe('Họ và tên cần tối thiểu 2 ký tự.');
    expect(regErrors.email).toBe('Địa chỉ email không đúng định dạng.');
    expect(regErrors.password).toBe('Mật khẩu cần tối thiểu 8 ký tự.');

    const loginErrors = validateAuthForm({
      isRegister: false,
      name: '',
      email: 'ok@example.com',
      password: 'short',
    });
    expect(loginErrors).toEqual({});
  });

  it('validates password reset confirmation mismatch', () => {
    const errors = validatePasswordResetForm({
      email: 'user@example.com',
      token: 'abc',
      password: 'password123',
      confirmation: 'different123',
    });
    expect(errors.confirmation).toBe('Mật khẩu xác nhận không khớp.');
  });
});
