import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/constants/api_config.dart';
import '../../core/constants/jlpt_levels.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/jlpt_level_picker.dart';
import '../../core/widgets/premium_widgets.dart';
import '../../data/remote/api_client.dart';
import '../providers/app_providers.dart';

class AccountSyncScreen extends ConsumerStatefulWidget {
  const AccountSyncScreen({super.key});

  @override
  ConsumerState<AccountSyncScreen> createState() => _AccountSyncScreenState();
}

class _AccountSyncScreenState extends ConsumerState<AccountSyncScreen> {
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  bool _isRegisterMode = false;
  bool _obscurePassword = true;
  bool _busy = false;
  String? _nameError;
  String? _emailError;
  String? _passwordError;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  void _showMsg(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _submitAuth() async {
    if (_busy) return;
    final errors = AppValidators.validateAuthForm(
      isRegister: _isRegisterMode,
      name: _nameCtrl.text,
      email: _emailCtrl.text,
      password: _passwordCtrl.text,
    );
    setState(() {
      _nameError = errors.name;
      _emailError = errors.email;
      _passwordError = errors.password;
    });
    if (errors.hasErrors) {
      _showMsg(errors.firstError!);
      return;
    }

    final cleanName = _nameCtrl.text.trim();
    final cleanEmail = AppValidators.normalizeEmail(_emailCtrl.text);
    setState(() => _busy = true);
    try {
      final notifier = ref.read(appSettingsProvider.notifier);
      if (_isRegisterMode) {
        await notifier.register(cleanName, cleanEmail, _passwordCtrl.text);
        _showMsg('Đăng ký và đồng bộ thành công!');
      } else {
        await notifier.login(cleanEmail, _passwordCtrl.text);
        _showMsg('Đăng nhập và đồng bộ thành công!');
      }
      if (mounted) {
        _passwordCtrl.clear();
        setState(() {
          _nameError = null;
          _emailError = null;
          _passwordError = null;
        });
      }
    } on ApiException catch (e) {
      if (mounted && e.fieldErrors.isNotEmpty) {
        setState(() {
          _nameError = e.fieldErrors['name'];
          _emailError = e.fieldErrors['email'];
          _passwordError = e.fieldErrors['password'];
        });
      }
      _showMsg(e.message);
    } catch (e) {
      _showMsg('$e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _submitGoogle() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await ref.read(appSettingsProvider.notifier).loginWithGoogle();
      _showMsg('Đăng nhập Google và đồng bộ thành công!');
    } catch (e) {
      _showMsg('$e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _requestPasswordReset(String fallbackEmail) async {
    if (_busy) return;
    final rawEmail = _emailCtrl.text.trim().isEmpty
        ? fallbackEmail
        : _emailCtrl.text.trim();
    final emailErr = AppValidators.validateEmail(rawEmail);
    if (emailErr != null) {
      setState(() => _emailError = emailErr);
      _showMsg(emailErr);
      return;
    }
    setState(() {
      _emailError = null;
      _busy = true;
    });
    try {
      _showMsg(
        await ref
            .read(appSettingsProvider.notifier)
            .requestPasswordReset(AppValidators.normalizeEmail(rawEmail)),
      );
    } catch (e) {
      _showMsg('$e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _openLegalPage(String path) async {
    final uri = Uri.parse('${ApiConfig.defaultBaseUrl}$path');
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok) {
      _showMsg('Không thể mở trình duyệt cho $uri');
    }
  }

  String _formatSyncTime(String iso) {
    final dt = DateTime.tryParse(iso)?.toLocal();
    if (dt == null) return iso;
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    final dd = dt.day.toString().padLeft(2, '0');
    final mo = dt.month.toString().padLeft(2, '0');
    return '$hh:$mm • $dd/$mo/${dt.year}';
  }

  InputDecoration _fieldDecoration(
    BuildContext context, {
    required String hint,
    required IconData icon,
    String? errorText,
    Widget? suffix,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return InputDecoration(
      hintText: hint,
      errorText: errorText,
      prefixIcon: Icon(
        icon,
        size: 20,
        color: isDark ? Colors.white60 : AppTheme.mutedTextLight,
      ),
      suffixIcon: suffix,
      filled: true,
      fillColor: isDark ? AppTheme.darkBg : const Color(0xFFFAF8F3),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: BorderSide(
          color: isDark ? AppTheme.darkBorder : AppTheme.cardBorderLight,
        ),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: BorderSide(
          color: isDark ? AppTheme.darkBorder : AppTheme.cardBorderLight,
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: const BorderSide(color: AppTheme.primaryIndigo, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: const BorderSide(color: AppTheme.sakuraAccent, width: 1.3),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: const BorderSide(color: AppTheme.sakuraAccent, width: 1.5),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(appSettingsProvider);
    final summaryAsync = ref.watch(dashboardSummaryProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(title: const Text('Tài khoản & Đồng bộ')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
        children: [
          // Top Indigo Cloud Banner
          Container(
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF121E38), Color(0xFF1F3864)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: AppTheme.primaryIndigo.withValues(alpha: 0.22),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: Stack(
                children: [
                  Positioned.fill(
                    child: CustomPaint(painter: SeigaihaPainter(opacity: 0.055)),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(18),
                    child: settings.isLoggedIn
                        ? Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  CircleAvatar(
                                    radius: 25,
                                    backgroundColor: AppTheme.sakuraAccent,
                                    foregroundColor: Colors.white,
                                    backgroundImage:
                                        settings.user!.avatarUrl != null
                                        ? NetworkImage(
                                            settings.user!.avatarUrl!,
                                          )
                                        : null,
                                    child: settings.user!.avatarUrl == null
                                        ? Text(
                                            settings.user!.name.isNotEmpty
                                                ? settings.user!.name[0]
                                                      .toUpperCase()
                                                : 'U',
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w900,
                                              fontSize: 18,
                                            ),
                                          )
                                        : null,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          settings.user!.name,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.w900,
                                            fontSize: 17,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          settings.user!.email,
                                          style: TextStyle(
                                            color: Colors.white.withValues(
                                              alpha: 0.78,
                                            ),
                                            fontSize: 12.5,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ],
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppTheme.matchaGreen.withValues(
                                        alpha: 0.25,
                                      ),
                                      borderRadius: BorderRadius.circular(999),
                                      border: Border.all(
                                        color: const Color(
                                          0xFF66E2AC,
                                        ).withValues(alpha: 0.45),
                                      ),
                                    ),
                                    child: const Text(
                                      'Cloud ON',
                                      style: TextStyle(
                                        color: Color(0xFF8FF0C4),
                                        fontSize: 11,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 14),
                              Wrap(
                                spacing: 8,
                                runSpacing: 6,
                                children: [
                                  summaryAsync.maybeWhen(
                                    data: (s) => _HeroPill(
                                      icon: Icons.cloud_upload_outlined,
                                      label: s.unsyncedChanges == 0
                                          ? 'Đã đồng bộ tất cả'
                                          : '${s.unsyncedChanges} thay đổi chờ gửi',
                                    ),
                                    orElse: () => const SizedBox.shrink(),
                                  ),
                                  if (settings.lastSyncedAt != null)
                                    _HeroPill(
                                      icon: Icons.schedule_rounded,
                                      label: _formatSyncTime(
                                        settings.lastSyncedAt!,
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          )
                        : Row(
                            children: [
                              Container(
                                width: 48,
                                height: 48,
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(15),
                                ),
                                child: const Icon(
                                  Icons.cloud_sync_rounded,
                                  color: Color(0xFFFFCA62),
                                  size: 26,
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Sao lưu tiến độ lên Cloud',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 16,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      'Đồng bộ lịch ôn SRS, XP và chủ đề đã ghim giữa Web và Android.',
                                      style: TextStyle(
                                        color: Colors.white.withValues(
                                          alpha: 0.78,
                                        ),
                                        fontSize: 12,
                                        height: 1.35,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Account Actions / Login Card
          if (settings.isLoggedIn)
            PremiumSurfaceCard(
              radius: 22,
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (!settings.user!.emailVerified) ...[
                    Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.warmAmber.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.mark_email_unread_outlined,
                            color: AppTheme.warmAmber,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          const Expanded(
                            child: Text(
                              'Email chưa xác minh',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed: _busy
                                ? null
                                : () async {
                                    setState(() => _busy = true);
                                    try {
                                      _showMsg(
                                        await ref
                                            .read(appSettingsProvider.notifier)
                                            .sendVerificationLink(),
                                      );
                                    } catch (e) {
                                      _showMsg('$e');
                                    } finally {
                                      if (mounted) setState(() => _busy = false);
                                    }
                                  },
                            child: const Text('Gửi lại'),
                          ),
                        ],
                      ),
                    ),
                  ],
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: AppTheme.sakuraAccent,
                            padding: const EdgeInsets.symmetric(vertical: 13),
                          ),
                          onPressed: _busy
                              ? null
                              : () async {
                                  setState(() => _busy = true);
                                  try {
                                    final msg = await ref
                                        .read(appSettingsProvider.notifier)
                                        .syncNow();
                                    _showMsg(msg);
                                  } catch (e) {
                                    _showMsg('$e');
                                  } finally {
                                    if (mounted) setState(() => _busy = false);
                                  }
                                },
                          icon: _busy
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.sync_rounded),
                          label: const Text('Đồng bộ ngay'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 13,
                          ),
                        ),
                        onPressed: _busy
                            ? null
                            : () => ref
                                  .read(appSettingsProvider.notifier)
                                  .logout(),
                        icon: const Icon(Icons.logout_rounded, size: 18),
                        label: const Text('Đăng xuất'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      TextButton(
                        onPressed: _busy
                            ? null
                            : () => _requestPasswordReset(settings.user!.email),
                        child: const Text('Đổi / Đặt lại mật khẩu'),
                      ),
                      const Spacer(),
                      TextButton.icon(
                        onPressed: _busy
                            ? null
                            : () async {
                                final confirmed = await showDialog<bool>(
                                  context: context,
                                  builder: (dialogContext) => AlertDialog(
                                    title: const Text('Xóa tài khoản?'),
                                    content: const Text(
                                      'Tài khoản và tiến độ đã đồng bộ sẽ bị xóa vĩnh viễn. Tiến độ lưu trên máy vẫn được giữ.',
                                    ),
                                    actions: [
                                      TextButton(
                                        onPressed: () =>
                                            Navigator.pop(dialogContext, false),
                                        child: const Text('Hủy'),
                                      ),
                                      FilledButton(
                                        style: FilledButton.styleFrom(
                                          backgroundColor: Colors.red,
                                        ),
                                        onPressed: () =>
                                            Navigator.pop(dialogContext, true),
                                        child: const Text('Xóa'),
                                      ),
                                    ],
                                  ),
                                );
                                if (confirmed != true) return;
                                setState(() => _busy = true);
                                try {
                                  await ref
                                      .read(appSettingsProvider.notifier)
                                      .deleteAccount();
                                  _showMsg('Tài khoản đã được xóa.');
                                } catch (e) {
                                  _showMsg('$e');
                                } finally {
                                  if (mounted) setState(() => _busy = false);
                                }
                              },
                        icon: const Icon(
                          Icons.delete_outline,
                          color: Colors.red,
                          size: 18,
                        ),
                        label: const Text(
                          'Xóa tài khoản',
                          style: TextStyle(color: Colors.red),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            )
          else
            PremiumSurfaceCard(
              radius: 24,
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Google Sign-In Button
                  Material(
                    color: isDark ? AppTheme.darkBg : Colors.white,
                    borderRadius: BorderRadius.circular(15),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(15),
                      onTap: _busy ? null : _submitGoogle,
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 13.5),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(15),
                          border: Border.all(
                            color: isDark
                                ? AppTheme.darkBorder
                                : AppTheme.cardBorderLight,
                            width: 1.3,
                          ),
                        ),
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            _GoogleLogo(),
                            SizedBox(width: 10),
                            Text(
                              'Tiếp tục với Google',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 15,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Row(
                      children: [
                        Expanded(child: Divider(height: 1)),
                        Padding(
                          padding: EdgeInsets.symmetric(horizontal: 12),
                          child: Text(
                            'hoặc dùng email',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.mutedTextLight,
                            ),
                          ),
                        ),
                        Expanded(child: Divider(height: 1)),
                      ],
                    ),
                  ),

                  // Custom Japanese-styled Pill Segmented Tab
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: isDark ? AppTheme.darkBg : const Color(0xFFF3EFE6),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        _AuthTabButton(
                          label: 'Đăng nhập',
                          selected: !_isRegisterMode,
                          onTap: () => setState(() {
                            _isRegisterMode = false;
                            _nameError = null;
                            _emailError = null;
                            _passwordError = null;
                          }),
                        ),
                        _AuthTabButton(
                          label: 'Đăng ký mới',
                          selected: _isRegisterMode,
                          onTap: () => setState(() {
                            _isRegisterMode = true;
                            _nameError = null;
                            _emailError = null;
                            _passwordError = null;
                          }),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  if (_isRegisterMode) ...[
                    TextField(
                      controller: _nameCtrl,
                      textCapitalization: TextCapitalization.words,
                      autofillHints: const [AutofillHints.name],
                      textInputAction: TextInputAction.next,
                      onChanged: (_) {
                        if (_nameError != null) {
                          setState(() => _nameError = null);
                        }
                      },
                      decoration: _fieldDecoration(
                        context,
                        hint: 'Họ và tên',
                        icon: Icons.person_outline_rounded,
                        errorText: _nameError,
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                  TextField(
                    controller: _emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    autofillHints: const [AutofillHints.email],
                    textInputAction: TextInputAction.next,
                    onChanged: (_) {
                      if (_emailError != null) {
                        setState(() => _emailError = null);
                      }
                    },
                    decoration: _fieldDecoration(
                      context,
                      hint: 'Địa chỉ email',
                      icon: Icons.mail_outline_rounded,
                      errorText: _emailError,
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _passwordCtrl,
                    obscureText: _obscurePassword,
                    autofillHints: [
                      _isRegisterMode
                          ? AutofillHints.newPassword
                          : AutofillHints.password,
                    ],
                    textInputAction: TextInputAction.done,
                    onChanged: (_) {
                      if (_passwordError != null) {
                        setState(() => _passwordError = null);
                      }
                    },
                    onSubmitted: (_) => _busy ? null : _submitAuth(),
                    decoration: _fieldDecoration(
                      context,
                      hint: _isRegisterMode
                          ? 'Mật khẩu (tối thiểu 8 ký tự)'
                          : 'Mật khẩu',
                      icon: Icons.lock_outline_rounded,
                      errorText: _passwordError,
                      suffix: IconButton(
                        onPressed: () => setState(
                          () => _obscurePassword = !_obscurePassword,
                        ),
                        icon: Icon(
                          _obscurePassword
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                          size: 20,
                        ),
                      ),
                    ),
                  ),

                  if (!_isRegisterMode)
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 4,
                          ),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        onPressed: _busy ? null : () => _requestPasswordReset(''),
                        child: const Text(
                          'Quên mật khẩu?',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    )
                  else
                    const SizedBox(height: 12),

                  const SizedBox(height: 4),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppTheme.sakuraAccent,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(15),
                      ),
                    ),
                    onPressed: _busy ? null : _submitAuth,
                    child: _busy
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.2,
                              color: Colors.white,
                            ),
                          )
                        : Text(
                            _isRegisterMode ? 'Tạo tài khoản' : 'Đăng nhập',
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
                            ),
                          ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 14),

          // Study Settings Card
          PremiumSurfaceCard(
            radius: 24,
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(7),
                      decoration: BoxDecoration(
                        color: AppTheme.primaryIndigo.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.tune_rounded,
                        size: 18,
                        color: AppTheme.primaryIndigo,
                      ),
                    ),
                    const SizedBox(width: 10),
                const Text(
                  'Cài đặt học tập',
                  style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
                ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Cấp độ JLPT đang học',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    TextButton.icon(
                      onPressed: () => showJlptLevelPickerSheet(context, ref),
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      icon: const Icon(Icons.info_outline_rounded, size: 15),
                      label: const Text(
                        'Chi tiết',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: kJlptLevels.map((meta) {
                    final selected = settings.preferredLevel == meta.code;
                    final isLast = meta.code == kJlptLevels.last.code;
                    return Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(right: isLast ? 0 : 6),
                        child: GestureDetector(
                          onTap: () => ref
                              .read(appSettingsProvider.notifier)
                              .setPreferredLevel(meta.code),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 160),
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            decoration: BoxDecoration(
                              color: selected
                                  ? AppTheme.primaryIndigo
                                  : Theme.of(context).scaffoldBackgroundColor,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: selected
                                    ? AppTheme.primaryIndigo
                                    : Theme.of(context).dividerColor,
                              ),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              meta.code,
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 13,
                                color: selected ? Colors.white : null,
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Mục tiêu mỗi ngày',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    SoftBadge(
                      label: '${settings.dailyGoal} thẻ / ngày',
                      color: AppTheme.sakuraAccent,
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [10, 20, 30, 50].map((goal) {
                    final selected = settings.dailyGoal == goal;
                    return Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(right: goal == 50 ? 0 : 8),
                        child: GestureDetector(
                          onTap: () => ref
                              .read(appSettingsProvider.notifier)
                              .setDailyGoal(goal),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 160),
                            padding: const EdgeInsets.symmetric(vertical: 9),
                            decoration: BoxDecoration(
                              color: selected
                                  ? AppTheme.primaryIndigo
                                  : (isDark
                                        ? AppTheme.darkBg
                                        : const Color(0xFFF6F3EC)),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: selected
                                    ? AppTheme.primaryIndigo
                                    : (isDark
                                          ? AppTheme.darkBorder
                                          : AppTheme.cardBorderLight),
                              ),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              '$goal',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 13.5,
                                color: selected
                                    ? Colors.white
                                    : (isDark
                                          ? Colors.white70
                                          : AppTheme.primaryIndigo),
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 6),
                SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    trackHeight: 4,
                    activeTrackColor: AppTheme.sakuraAccent,
                    inactiveTrackColor: AppTheme.primaryIndigo.withValues(
                      alpha: 0.1,
                    ),
                    thumbColor: AppTheme.sakuraAccent,
                    overlayColor: AppTheme.sakuraAccent.withValues(alpha: 0.14),
                    tickMarkShape: SliderTickMarkShape.noTickMark,
                    thumbShape: const RoundSliderThumbShape(
                      enabledThumbRadius: 7,
                    ),
                  ),
                  child: Slider(
                    min: 5,
                    max: 60,
                    divisions: 11,
                    value: settings.dailyGoal.toDouble().clamp(5, 60),
                    onChanged: (v) => ref
                        .read(appSettingsProvider.notifier)
                        .setDailyGoal(v.round()),
                  ),
                ),
                const Divider(height: 16),
                _SettingSwitchRow(
                  icon: Icons.subtitles_outlined,
                  iconColor: AppTheme.primaryIndigo,
                  title: 'Hiện Furigana (cách đọc)',
                  subtitle: 'Hiển thị phiên âm Hiragana nhỏ phía trên Kanji',
                  value: settings.showFurigana,
                  onChanged: (v) =>
                      ref.read(appSettingsProvider.notifier).toggleFurigana(v),
                ),
                _SettingSwitchRow(
                  icon: Icons.spellcheck_rounded,
                  iconColor: AppTheme.matchaGreen,
                  title: 'Hiện Romaji',
                  subtitle: 'Phiên âm Latin hỗ trợ người mới bắt đầu',
                  value: settings.showRomaji,
                  onChanged: (v) =>
                      ref.read(appSettingsProvider.notifier).toggleRomaji(v),
                ),
                _SettingSwitchRow(
                  icon: Icons.dark_mode_outlined,
                  iconColor: AppTheme.warmAmber,
                  title: 'Giao diện tối (Dark Mode)',
                  subtitle: 'Dịu mắt khi ôn tập vào buổi tối',
                  value: settings.darkMode,
                  onChanged: (v) =>
                      ref.read(appSettingsProvider.notifier).toggleDarkMode(v),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Data Management Card
          PremiumSurfaceCard(
            radius: 22,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Column(
              children: [
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryIndigo.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: const Icon(
                      Icons.download_rounded,
                      color: AppTheme.primaryIndigo,
                      size: 20,
                    ),
                  ),
                  title: const Text(
                    'Cập nhật dữ liệu bài học',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                  ),
                  subtitle: const Text(
                    'Tải bộ từ vựng, Kanji và ngữ pháp mới nhất',
                    style: TextStyle(fontSize: 12),
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: _busy
                      ? null
                      : () async {
                          setState(() => _busy = true);
                          try {
                            final msg = await ref
                                .read(appSettingsProvider.notifier)
                                .refreshContentFromServer();
                            _showMsg(msg);
                          } catch (e) {
                            _showMsg('$e');
                          } finally {
                            if (mounted) setState(() => _busy = false);
                          }
                        },
                ),
                const Divider(height: 1),
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppTheme.sakuraAccent.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: const Icon(
                      Icons.restart_alt_rounded,
                      color: AppTheme.sakuraAccent,
                      size: 20,
                    ),
                  ),
                  title: const Text(
                    'Đặt lại tiến độ trên thiết bị',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                      color: AppTheme.sakuraAccent,
                    ),
                  ),
                  subtitle: const Text(
                    'Xóa thẻ đang học cục bộ để bắt đầu lại từ đầu',
                    style: TextStyle(fontSize: 12),
                  ),
                  onTap: () async {
                    final ok = await showDialog<bool>(
                      context: context,
                      builder: (dCtx) => AlertDialog(
                        title: const Text('Đặt lại tiến độ?'),
                        content: const Text(
                          'Toàn bộ lịch ôn SRS chưa đồng bộ trên thiết bị này sẽ bị xóa. Bạn có chắc muốn tiếp tục?',
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(dCtx, false),
                            child: const Text('Hủy'),
                          ),
                          FilledButton(
                            style: FilledButton.styleFrom(
                              backgroundColor: AppTheme.sakuraAccent,
                            ),
                            onPressed: () => Navigator.pop(dCtx, true),
                            child: const Text('Đặt lại'),
                          ),
                        ],
                      ),
                    );
                    if (ok != true) return;
                    await ref.read(appDatabaseProvider).resetStudyProgress();
                    ref.invalidate(dashboardSummaryProvider);
                    _showMsg('Đã đặt lại tiến độ học trên thiết bị.');
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Legal & Account Deletion Links
          PremiumSurfaceCard(
            radius: 22,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            child: Column(
              children: [
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryIndigo.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: const Icon(
                      Icons.privacy_tip_outlined,
                      color: AppTheme.primaryIndigo,
                      size: 20,
                    ),
                  ),
                  title: const Text(
                    'Chính sách quyền riêng tư',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                  ),
                  trailing: const Icon(Icons.open_in_new_rounded, size: 18),
                  onTap: () => _openLegalPage('/privacy'),
                ),
                const Divider(height: 1),
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppTheme.sakuraAccent.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: const Icon(
                      Icons.person_remove_outlined,
                      color: AppTheme.sakuraAccent,
                      size: 20,
                    ),
                  ),
                  title: const Text(
                    'Hướng dẫn xóa tài khoản',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                  ),
                  trailing: const Icon(Icons.open_in_new_rounded, size: 18),
                  onTap: () => _openLegalPage('/delete-account'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroPill extends StatelessWidget {
  const _HeroPill({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: const Color(0xFFFFCA62)),
          const SizedBox(width: 5),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _AuthTabButton extends StatelessWidget {
  const _AuthTabButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: selected ? AppTheme.primaryIndigo : Colors.transparent,
            borderRadius: BorderRadius.circular(11),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 13.5,
              color: selected ? Colors.white : AppTheme.mutedTextLight,
            ),
          ),
        ),
      ),
    );
  }
}

class _SettingSwitchRow extends StatelessWidget {
  const _SettingSwitchRow({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return SwitchListTile(
      contentPadding: EdgeInsets.zero,
      secondary: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: iconColor.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(11),
        ),
        child: Icon(icon, size: 19, color: iconColor),
      ),
      title: Text(
        title,
        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
      ),
      subtitle: Text(subtitle, style: const TextStyle(fontSize: 11.5)),
      value: value,
      activeTrackColor: AppTheme.primaryIndigo,
      onChanged: onChanged,
    );
  }
}

class _GoogleLogo extends StatelessWidget {
  const _GoogleLogo();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 20,
      height: 20,
      child: CustomPaint(painter: _GoogleGPainter()),
    );
  }
}

class _GoogleGPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final stroke = size.width * 0.2;
    final rect = Rect.fromLTWH(
      stroke / 2,
      stroke / 2,
      size.width - stroke,
      size.height - stroke,
    );
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.butt;

    // Red top arc
    paint.color = const Color(0xFFEA4335);
    canvas.drawArc(rect, -math.pi * 0.8, math.pi * 0.55, false, paint);
    // Yellow left arc
    paint.color = const Color(0xFFFBBC05);
    canvas.drawArc(rect, math.pi * 0.72, math.pi * 0.48, false, paint);
    // Green bottom arc
    paint.color = const Color(0xFF34A853);
    canvas.drawArc(rect, math.pi * 0.18, math.pi * 0.54, false, paint);
    // Blue right arc + horizontal bar
    paint.color = const Color(0xFF4285F4);
    canvas.drawArc(rect, -math.pi * 0.02, math.pi * 0.22, false, paint);

    final barPaint = Paint()
      ..color = const Color(0xFF4285F4)
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(size.width * 0.52, size.height * 0.5),
      Offset(size.width * 0.9, size.height * 0.5),
      barPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
