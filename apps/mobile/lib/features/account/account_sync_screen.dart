import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/premium_widgets.dart';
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
  bool _busy = false;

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
    setState(() => _busy = true);
    try {
      final notifier = ref.read(appSettingsProvider.notifier);
      if (_isRegisterMode) {
        await notifier.register(
          _nameCtrl.text.trim(),
          _emailCtrl.text.trim(),
          _passwordCtrl.text,
        );
        _showMsg('Đăng ký và đồng bộ thành công!');
      } else {
        await notifier.login(_emailCtrl.text.trim(), _passwordCtrl.text);
        _showMsg('Đăng nhập và đồng bộ thành công!');
      }
    } catch (e) {
      _showMsg('$e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(appSettingsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Tài khoản & Đồng bộ')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 28),
        children: [
          if (settings.isLoggedIn)
            PremiumSurfaceCard(
              radius: 22,
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const CircleAvatar(
                        radius: 22,
                        backgroundColor: AppTheme.primaryIndigo,
                        foregroundColor: Colors.white,
                        child: Icon(Icons.person_rounded),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              settings.user!.name,
                              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                            ),
                            Text(settings.user!.email, style: Theme.of(context).textTheme.bodySmall),
                          ],
                        ),
                      ),
                      const SoftBadge(label: 'Đã kết nối', color: AppTheme.matchaGreen),
                    ],
                  ),
                  if (settings.lastSyncedAt != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      'Đồng bộ gần nhất: ${settings.lastSyncedAt}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(backgroundColor: AppTheme.sakuraAccent),
                          onPressed: _busy
                              ? null
                              : () async {
                                  setState(() => _busy = true);
                                  try {
                                    final msg = await ref.read(appSettingsProvider.notifier).syncNow();
                                    _showMsg(msg);
                                  } catch (e) {
                                    _showMsg('$e');
                                  } finally {
                                    if (mounted) setState(() => _busy = false);
                                  }
                                },
                          icon: const Icon(Icons.sync_rounded),
                          label: const Text('Đồng bộ ngay'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      OutlinedButton(
                        onPressed: _busy ? null : () => ref.read(appSettingsProvider.notifier).logout(),
                        child: const Text('Đăng xuất'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: _busy
                          ? null
                          : () async {
                              setState(() => _busy = true);
                              try {
                                final msg = await ref.read(appSettingsProvider.notifier).refreshContentFromServer();
                                _showMsg(msg);
                              } catch (e) {
                                _showMsg('$e');
                              } finally {
                                if (mounted) setState(() => _busy = false);
                              }
                            },
                      icon: const Icon(Icons.download_rounded, size: 18),
                      label: const Text('Cập nhật bài học mới nhất'),
                    ),
                  ),
                ],
              ),
            )
          else
            PremiumSurfaceCard(
              radius: 22,
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Đăng nhập để sao lưu tiến độ học tập trên mọi thiết bị.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 12),
                  SegmentedButton<bool>(
                    segments: const [
                      ButtonSegment(value: false, label: Text('Đăng nhập')),
                      ButtonSegment(value: true, label: Text('Đăng ký')),
                    ],
                    selected: {_isRegisterMode},
                    onSelectionChanged: (v) => setState(() => _isRegisterMode = v.first),
                  ),
                  const SizedBox(height: 14),
                  if (_isRegisterMode) ...[
                    TextField(
                      controller: _nameCtrl,
                      decoration: const InputDecoration(labelText: 'Họ tên'),
                    ),
                    const SizedBox(height: 10),
                  ],
                  TextField(
                    controller: _emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(labelText: 'Email'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _passwordCtrl,
                    obscureText: true,
                    decoration: const InputDecoration(labelText: 'Mật khẩu'),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      style: FilledButton.styleFrom(backgroundColor: AppTheme.sakuraAccent),
                      onPressed: _busy ? null : _submitAuth,
                      child: Text(_isRegisterMode ? 'Tạo tài khoản' : 'Đăng nhập'),
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 14),
          PremiumSurfaceCard(
            radius: 22,
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Cài đặt học tập', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Mục tiêu mỗi ngày'),
                    SoftBadge(label: '${settings.dailyGoal} thẻ', color: AppTheme.primaryIndigo),
                  ],
                ),
                Slider(
                  min: 5,
                  max: 60,
                  divisions: 11,
                  value: settings.dailyGoal.toDouble().clamp(5, 60),
                  onChanged: (v) => ref.read(appSettingsProvider.notifier).setDailyGoal(v.round()),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Hiện Furigana (cách đọc)'),
                  value: settings.showFurigana,
                  onChanged: (v) => ref.read(appSettingsProvider.notifier).toggleFurigana(v),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Hiện Romaji'),
                  value: settings.showRomaji,
                  onChanged: (v) => ref.read(appSettingsProvider.notifier).toggleRomaji(v),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Giao diện tối (Dark Mode)'),
                  value: settings.darkMode,
                  onChanged: (v) => ref.read(appSettingsProvider.notifier).toggleDarkMode(v),
                ),
                const Divider(),
                TextButton.icon(
                  style: TextButton.styleFrom(foregroundColor: AppTheme.sakuraAccent),
                  onPressed: () async {
                    await ref.read(appDatabaseProvider).resetStudyProgress();
                    ref.invalidate(dashboardSummaryProvider);
                    _showMsg('Đã đặt lại tiến độ học trên thiết bị.');
                  },
                  icon: const Icon(Icons.restart_alt_rounded),
                  label: const Text('Đặt lại tiến độ học trên thiết bị'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
