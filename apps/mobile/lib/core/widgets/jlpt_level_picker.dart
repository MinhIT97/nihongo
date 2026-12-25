import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nihongo_flow/core/constants/jlpt_levels.dart';
import 'package:nihongo_flow/core/theme/app_theme.dart';
import 'package:nihongo_flow/features/providers/app_providers.dart';

/// Tappable pill showing the active JLPT level and opening the picker sheet.
class JlptLevelPill extends ConsumerWidget {
  const JlptLevelPill({
    super.key,
    this.onDarkBackground = false,
    this.compact = false,
  });

  final bool onDarkBackground;
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final level = ref.watch(
      appSettingsProvider.select((s) => s.preferredLevel),
    );
    final bgColor = onDarkBackground
        ? AppTheme.sakuraAccent
        : AppTheme.primaryIndigo.withValues(alpha: 0.08);
    final fgColor = onDarkBackground ? Colors.white : AppTheme.primaryIndigo;
    final borderColor = onDarkBackground
        ? Colors.white.withValues(alpha: 0.16)
        : AppTheme.primaryIndigo.withValues(alpha: 0.14);

    return Material(
      color: bgColor,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: () => showJlptLevelPickerSheet(context, ref),
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 10 : 12,
            vertical: compact ? 5 : 6,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: borderColor),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                compact ? level : 'JLPT $level',
                style: TextStyle(
                  color: fgColor,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(width: 2),
              Icon(Icons.keyboard_arrow_down_rounded, size: 16, color: fgColor),
            ],
          ),
        ),
      ),
    );
  }
}

/// Opens a bottom sheet letting users switch between JLPT N5..N1 cleanly.
Future<void> showJlptLevelPickerSheet(
  BuildContext context,
  WidgetRef ref,
) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) {
      return Consumer(
        builder: (context, sheetRef, _) {
          final currentLevel = sheetRef.watch(
            appSettingsProvider.select((s) => s.preferredLevel),
          );
          final countsAsync = sheetRef.watch(levelCountsProvider);
          final countsMap = countsAsync.valueOrNull ?? const {};

          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Chọn cấp độ JLPT',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Tài liệu từ vựng, Kanji, ngữ pháp và đề thi sẽ hiển thị theo cấp độ bạn chọn. Kana Studio luôn mở cho mọi cấp độ.',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppTheme.mutedTextLight,
                    ),
                  ),
                  const SizedBox(height: 16),
                  ...kJlptLevels.map((meta) {
                    final isSelected = currentLevel == meta.code;
                    final stats = countsMap[meta.code];
                    final total =
                        (stats?.vocab ?? 0) +
                        (stats?.kanji ?? 0) +
                        (stats?.grammar ?? 0);
                    final isReady = total > 0;

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () {
                          sheetRef
                              .read(appSettingsProvider.notifier)
                              .setPreferredLevel(meta.code);
                          Navigator.of(ctx).pop();
                        },
                        child: Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16),
                            color: isSelected
                                ? AppTheme.primaryIndigo.withValues(alpha: 0.08)
                                : Theme.of(context).cardTheme.color,
                            border: Border.all(
                              color: isSelected
                                  ? AppTheme.primaryIndigo
                                  : Theme.of(context).dividerColor,
                              width: isSelected ? 1.6 : 1,
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 46,
                                height: 46,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(12),
                                  color: isSelected
                                      ? AppTheme.primaryIndigo
                                      : AppTheme.primaryIndigo.withValues(
                                          alpha: 0.08,
                                        ),
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  meta.code,
                                  style: TextStyle(
                                    color: isSelected
                                        ? Colors.white
                                        : AppTheme.primaryIndigo,
                                    fontWeight: FontWeight.w900,
                                    fontSize: 15,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Flexible(
                                          child: Text(
                                            meta.titleVi,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w800,
                                              fontSize: 14,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            borderRadius: BorderRadius.circular(
                                              10,
                                            ),
                                            color: isReady
                                                ? AppTheme.matchaGreen
                                                      .withValues(alpha: 0.14)
                                                : AppTheme.warmAmber.withValues(
                                                    alpha: 0.18,
                                                  ),
                                          ),
                                          child: Text(
                                            isReady ? 'Sẵn sàng' : 'Sắp mở',
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w700,
                                              color: isReady
                                                  ? AppTheme.matchaGreen
                                                  : const Color(0xFF9A6208),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      isReady
                                          ? '${stats?.vocab ?? 0} từ vựng • ${stats?.kanji ?? 0} Kanji • ${stats?.grammar ?? 0} ngữ pháp'
                                          : meta.subtitleVi,
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall
                                          ?.copyWith(
                                            color: AppTheme.mutedTextLight,
                                          ),
                                    ),
                                  ],
                                ),
                              ),
                              if (isSelected)
                                const Icon(
                                  Icons.check_circle_rounded,
                                  color: AppTheme.primaryIndigo,
                                ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
                  const SizedBox(height: 6),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        final messenger = ScaffoldMessenger.of(context);
                        Navigator.of(ctx).pop();
                        try {
                          final msg = await sheetRef
                              .read(appSettingsProvider.notifier)
                              .refreshContentFromServer();
                          messenger.showSnackBar(SnackBar(content: Text(msg)));
                        } catch (err) {
                          messenger.showSnackBar(
                            SnackBar(content: Text('Không tải được gói mới: $err')),
                          );
                        }
                      },
                      icon: const Icon(Icons.cloud_download_outlined, size: 18),
                      label: const Text('Cập nhật gói bài học từ máy chủ'),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      );
    },
  );
}

/// Shared empty-state card shown when an upcoming JLPT level has no content yet.
class JlptEmptyLevelCard extends ConsumerWidget {
  const JlptEmptyLevelCard({
    super.key,
    required this.level,
    required this.sectionTitle,
    this.compact = false,
  });

  final String level;
  final String sectionTitle;
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(compact ? 16 : 22),
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppTheme.warmAmber.withValues(alpha: 0.45),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: AppTheme.warmAmber.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              'JLPT $level • Sắp mở rộng',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: Color(0xFF9A6208),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Chưa có gói $sectionTitle $level',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Khung bài học JLPT $level đã sẵn sàng. Khi cập nhật gói $level mới, nội dung sẽ tự động hiển thị tại đây.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: AppTheme.mutedTextLight,
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: [
              ElevatedButton.icon(
                onPressed: () {
                  ref
                      .read(appSettingsProvider.notifier)
                      .setPreferredLevel('N5');
                },
                icon: const Icon(Icons.bolt_rounded, size: 18),
                label: const Text('Quay về JLPT N5'),
              ),
              OutlinedButton.icon(
                onPressed: () => showJlptLevelPickerSheet(context, ref),
                icon: const Icon(Icons.layers_rounded, size: 18),
                label: const Text('Đổi cấp độ'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
