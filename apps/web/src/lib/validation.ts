export interface FieldErrors {
  name?: string;
  email?: string;
  password?: string;
  confirmation?: string;
}

const EMAIL_PATTERN = /^[^\s@]+@[^\s@]+\.[^\s@]{2,}$/;

export function normalizeEmail(raw: string): string {
  return raw.trim().toLowerCase();
}

export function validateEmail(raw: string): string | undefined {
  const email = normalizeEmail(raw);
  if (!email) return 'Vui lòng nhập địa chỉ email.';
  if (email.length > 255) return 'Địa chỉ email không được vượt quá 255 ký tự.';
  if (!EMAIL_PATTERN.test(email)) return 'Địa chỉ email không đúng định dạng.';
  return undefined;
}

export function validateAuthForm(input: {
  isRegister: boolean;
  name: string;
  email: string;
  password: string;
}): FieldErrors {
  const errors: FieldErrors = {};
  if (input.isRegister) {
    const trimmedName = input.name.trim();
    if (!trimmedName) errors.name = 'Vui lòng nhập họ và tên.';
    else if (trimmedName.length < 2) errors.name = 'Họ và tên cần tối thiểu 2 ký tự.';
    else if (trimmedName.length > 100) errors.name = 'Họ và tên không được vượt quá 100 ký tự.';
  }

  const emailErr = validateEmail(input.email);
  if (emailErr) errors.email = emailErr;

  if (!input.password) {
    errors.password = 'Vui lòng nhập mật khẩu.';
  } else if (input.isRegister && input.password.length < 8) {
    errors.password = 'Mật khẩu cần tối thiểu 8 ký tự.';
  } else if (input.password.length > 128) {
    errors.password = 'Mật khẩu không được vượt quá 128 ký tự.';
  }

  return errors;
}

export function validatePasswordResetForm(input: {
  email: string;
  token: string;
  password: string;
  confirmation: string;
}): FieldErrors {
  const errors: FieldErrors = {};
  const emailErr = validateEmail(input.email);
  if (emailErr) errors.email = emailErr;
  if (!input.token.trim()) {
    errors.password = 'Liên kết đặt lại mật khẩu không hợp lệ hoặc bị thiếu.';
  } else if (!input.password) {
    errors.password = 'Vui lòng nhập mật khẩu mới.';
  } else if (input.password.length < 8) {
    errors.password = 'Mật khẩu cần tối thiểu 8 ký tự.';
  } else if (input.password.length > 128) {
    errors.password = 'Mật khẩu không được vượt quá 128 ký tự.';
  }
  if (!input.confirmation) {
    errors.confirmation = 'Vui lòng nhập lại mật khẩu xác nhận.';
  } else if (input.password !== input.confirmation) {
    errors.confirmation = 'Mật khẩu xác nhận không khớp.';
  }
  return errors;
}
