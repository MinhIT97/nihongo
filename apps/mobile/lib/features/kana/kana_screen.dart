import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/premium_widgets.dart';
import '../../data/models/kana_item.dart';
import '../providers/app_providers.dart';
import 'kana_practice_canvas.dart';
import 'kana_quiz_screen.dart';

class KanaScreen extends ConsumerStatefulWidget {
  const KanaScreen({super.key});

  @override
  ConsumerState<KanaScreen> createState() => _KanaScreenState();
}

class _KanaScreenState extends ConsumerState<KanaScreen> {
  String _selectedType = 'hiragana';
  String _selectedCategory = 'seion';

  @override
  Widget build(BuildContext context) {
    final db = ref.watch(appDatabaseProvider);
    final showRomaji = ref.watch(appSettingsProvider).showRomaji;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Kana Studio'),
        actions: [
          FutureBuilder<List<KanaItem>>(
            future: db.getKanas(type: _selectedType),
            builder: (context, snapshot) {
              final items = snapshot.data ?? const [];
              return Padding(
                padding: const EdgeInsets.only(right: 12),
                child: FilledButton.tonalIcon(
                  onPressed: items.isEmpty
                      ? null
                      : () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => KanaQuizScreen(
                                items: items,
                                title: _selectedType == 'hiragana' ? 'Quiz Hiragana' : 'Quiz Katakana',
                              ),
                            ),
                          );
                        },
                  icon: const Icon(Icons.quiz_rounded, size: 18),
                  label: const Text('Kiểm tra'),
                ),
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: isDark ? AppTheme.darkSurface : Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: isDark ? AppTheme.darkBorder : AppTheme.cardBorderLight),
              ),
              child: Row(
                children: [
                  _TypeTabButton(
                    label: 'Hiragana  あ',
                    selected: _selectedType == 'hiragana',
                    onTap: () => setState(() => _selectedType = 'hiragana'),
                  ),
                  _TypeTabButton(
                    label: 'Katakana  ア',
                    selected: _selectedType == 'katakana',
                    onTap: () => setState(() => _selectedType = 'katakana'),
                  ),
                ],
              ),
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Row(
              children: [
                _buildCategoryChip('seion', 'Cơ bản (Seion)'),
                const SizedBox(width: 8),
                _buildCategoryChip('dakuon', 'Âm đục (Dakuon)'),
                const SizedBox(width: 8),
                _buildCategoryChip('handakuon', 'Âm bán đục'),
                const SizedBox(width: 8),
                _buildCategoryChip('yoon', 'Âm ghép (Yoon)'),
              ],
            ),
          ),
          Expanded(
            child: FutureBuilder<List<KanaItem>>(
              future: db.getKanas(type: _selectedType, category: _selectedCategory),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                final items = snapshot.data ?? const [];
                if (items.isEmpty) {
                  return const Center(child: Text('Chưa có dữ liệu cho nhóm này.'));
                }

                return GridView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 5,
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                    childAspectRatio: 0.82,
                  ),
                  itemCount: items.length,
                  itemBuilder: (context, index) {
                    final item = items[index];
                    return PremiumSurfaceCard(
                      radius: 16,
                      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
                      onTap: () {
                        ref.read(ttsServiceProvider).speak(item.char);
                        _showKanaDetail(context, items, index);
                      },
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              item.char,
                              style: TextStyle(
                                fontSize: item.char.length > 1 ? 20 : 25,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          if (showRomaji) ...[
                            const SizedBox(height: 2),
                            Text(
                              item.romaji,
                              style: TextStyle(
                                fontSize: 12,
                                color: isDark ? const Color(0xFF8AB4FF) : AppTheme.sakuraAccent,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryChip(String value, String label) {
    final selected = _selectedCategory == value;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return ChoiceChip(
      label: Text(
        label,
        style: TextStyle(
          color: selected
              ? Colors.white
              : (isDark ? Colors.white : AppTheme.primaryIndigo),
          fontWeight: FontWeight.w700,
        ),
      ),
      showCheckmark: false,
      selected: selected,
      backgroundColor: isDark ? AppTheme.darkSurface : Colors.white,
      selectedColor: AppTheme.primaryIndigo,
      onSelected: (_) => setState(() => _selectedCategory = value),
    );
  }

  void _showKanaDetail(BuildContext context, List<KanaItem> list, int index) {
    final item = list[index];
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 78,
                    height: 78,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          AppTheme.primaryIndigo.withValues(alpha: 0.12),
                          AppTheme.sakuraAccent.withValues(alpha: 0.08),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(22),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      item.char,
                      style: const TextStyle(fontSize: 44, fontWeight: FontWeight.w800),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.romaji.toUpperCase(),
                          style: Theme.of(ctx).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            SoftBadge(label: item.type, color: AppTheme.primaryIndigo),
                            const SizedBox(width: 6),
                            SoftBadge(label: '${item.strokeCount} nét', color: AppTheme.sakuraAccent),
                          ],
                        ),
                      ],
                    ),
                  ),
                  IconButton.filledTonal(
                    onPressed: () => ref.read(ttsServiceProvider).speak(item.char),
                    icon: const Icon(Icons.volume_up_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              if (item.mnemonic != null)
                PremiumSurfaceCard(
                  padding: const EdgeInsets.all(14),
                  radius: 16,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.lightbulb_outline_rounded, color: AppTheme.warmAmber, size: 20),
                      const SizedBox(width: 10),
                      Expanded(child: Text(item.mnemonic!)),
                    ],
                  ),
                ),
              if (item.exampleWord != null) ...[
                const SizedBox(height: 12),
                PremiumSurfaceCard(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  radius: 16,
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Từ ví dụ', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                            Text(
                              '${item.exampleWord} — ${item.exampleMeaning ?? ''}',
                              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => ref.read(ttsServiceProvider).speak(item.exampleWord!),
                        icon: const Icon(Icons.volume_up_rounded),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(backgroundColor: AppTheme.sakuraAccent),
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => KanaPracticeCanvasScreen(items: list, initialIndex: index),
                      ),
                    );
                  },
                  icon: const Icon(Icons.draw_rounded),
                  label: const Text('Mở bảng tập viết nét'),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _TypeTabButton extends StatelessWidget {
  const _TypeTabButton({required this.label, required this.selected, required this.onTap});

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
          padding: const EdgeInsets.symmetric(vertical: 11),
          decoration: BoxDecoration(
            color: selected ? AppTheme.primaryIndigo : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: selected ? Colors.white : AppTheme.mutedTextLight,
            ),
          ),
        ),
      ),
    );
  }
}
