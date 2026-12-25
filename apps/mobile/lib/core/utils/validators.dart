class AuthFormErrors {
  const AuthFormErrors({this.name, this.email, this.password});

  final String? name;
  final String? email;
  final String? password;

  bool get hasErrors => name != null || email != null || password != null;
  String? get firstError => name ?? email ?? password;
}

class AppValidators {
  static final RegExp _emailPattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$');

  static String normalizeEmail(String raw) => raw.trim().toLowerCase();

  static String? validateEmail(String raw) {
    final email = normalizeEmail(raw);
    if (email.isEmpty) return 'Vui lòng nhập địa chỉ email.';
    if (email.length > 255) return 'Địa chỉ email không được vượt quá 255 ký tự.';
    if (!_emailPattern.hasMatch(email)) {
      return 'Địa chỉ email không đúng định dạng.';
    }
    return null;
  }

  static AuthFormErrors validateAuthForm({
    required bool isRegister,
    required String name,
    required String email,
    required String password,
  }) {
    String? nameErr;
    if (isRegister) {
      final trimmedName = name.trim();
      if (trimmedName.isEmpty) {
        nameErr = 'Vui lòng nhập họ và tên.';
      } else if (trimmedName.length < 2) {
        nameErr = 'Họ và tên cần tối thiểu 2 ký tự.';
      } else if (trimmedName.length > 100) {
        nameErr = 'Họ và tên không được vượt quá 100 ký tự.';
      }
    }

    final emailErr = validateEmail(email);

    String? passwordErr;
    if (password.isEmpty) {
      passwordErr = 'Vui lòng nhập mật khẩu.';
    } else if (isRegister && password.length < 8) {
      passwordErr = 'Mật khẩu cần tối thiểu 8 ký tự.';
    } else if (password.length > 128) {
      passwordErr = 'Mật khẩu không được vượt quá 128 ký tự.';
    }

    return AuthFormErrors(
      name: nameErr,
      email: emailErr,
      password: passwordErr,
    );
  }
}
