import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../account/account_sync_screen.dart';
import '../dashboard/dashboard_screen.dart';
import '../grammar/grammar_screen.dart';
import '../kana/kana_screen.dart';
import '../providers/app_providers.dart';
import '../study/vocab_kanji_hub_screen.dart';

class HomeShell extends ConsumerStatefulWidget {
  const HomeShell({super.key});

  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<HomeShell> {
  int _tabIndex = 0;

  static const _tabs = [
    (icon: Icons.home_outlined, activeIcon: Icons.home_rounded, label: 'Chính'),
    (icon: Icons.translate_outlined, activeIcon: Icons.translate_rounded, label: 'Kana'),
    (icon: Icons.style_outlined, activeIcon: Icons.style_rounded, label: 'Từ/Kanji'),
    (icon: Icons.menu_book_outlined, activeIcon: Icons.menu_book_rounded, label: 'Ngữ pháp'),
    (icon: Icons.cloud_sync_outlined, activeIcon: Icons.cloud_sync_rounded, label: 'Đồng bộ'),
  ];

  @override
  Widget build(BuildContext context) {
    final initAsync = ref.watch(appInitProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return initAsync.when(
      loading: () => Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: Image.asset(
                  'assets/images/app_icon.png',
                  width: 72,
                  height: 72,
                  errorBuilder: (_, _, _) => Container(
                    width: 72,
                    height: 72,
                    color: AppTheme.primaryIndigo,
                    alignment: Alignment.center,
                    child: const Text('あ', style: TextStyle(color: Colors.white, fontSize: 34)),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              const CircularProgressIndicator(strokeWidth: 3),
              const SizedBox(height: 14),
              const Text('Đang chuẩn bị dữ liệu tiếng Nhật...', style: TextStyle(fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      ),
      error: (err, _) => Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text('Không thể nạp dữ liệu học tập: $err'),
          ),
        ),
      ),
      data: (_) {
        final screens = [
          DashboardScreen(onSwitchTab: (i) => setState(() => _tabIndex = i)),
          const KanaScreen(),
          const VocabKanjiHubScreen(),
          const GrammarScreen(),
          const AccountSyncScreen(),
        ];

        return Scaffold(
          body: IndexedStack(index: _tabIndex, children: screens),
          bottomNavigationBar: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 4, 14, 10),
              child: Container(
                height: 66,
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                decoration: BoxDecoration(
                  color: isDark ? AppTheme.darkSurface : Colors.white,
                  borderRadius: BorderRadius.circular(26),
                  border: Border.all(
                    color: isDark ? AppTheme.darkBorder : AppTheme.cardBorderLight,
                    width: 1,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppTheme.primaryIndigo.withValues(alpha: isDark ? 0.35 : 0.10),
                      blurRadius: 24,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Row(
                  children: List.generate(_tabs.length, (i) {
                    final tab = _tabs[i];
                    final selected = _tabIndex == i;
                    return Expanded(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => setState(() => _tabIndex = i),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 220),
                          curve: Curves.easeOutCubic,
                          margin: const EdgeInsets.symmetric(horizontal: 2),
                          decoration: BoxDecoration(
                            color: selected
                                ? AppTheme.sakuraAccent.withValues(alpha: 0.12)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                selected ? tab.activeIcon : tab.icon,
                                size: 22,
                                color: selected
                                    ? AppTheme.sakuraAccent
                                    : (isDark ? Colors.white60 : AppTheme.mutedTextLight),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                tab.label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                                  color: selected
                                      ? AppTheme.sakuraAccent
                                      : (isDark ? Colors.white60 : AppTheme.mutedTextLight),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
