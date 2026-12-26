import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/premium_widgets.dart';
import '../providers/app_providers.dart';

class ConjugationEntry {
  const ConjugationEntry({
    required this.group,
    required this.dictionary,
    required this.reading,
    required this.meaningVi,
    required this.masu,
    required this.te,
    required this.nai,
    required this.ta,
    required this.potential,
    required this.tipVi,
  });

  final String group;
  final String dictionary;
  final String reading;
  final String meaningVi;
  final String masu;
  final String te;
  final String nai;
  final String ta;
  final String potential;
  final String tipVi;
}

const List<ConjugationEntry> kConjugationEntries = [
  ConjugationEntry(
    group: 'Nhóm I (五段)',
    dictionary: '書く',
    reading: 'かく',
    meaningVi: 'Viết',
    masu: '書きます',
    te: '書いて',
    nai: '書かない',
    ta: '書いた',
    potential: '書ける',
    tipVi: 'Đuôi く → thể て đổi thành いて, khả năng đổi u → e + る.',
  ),
  ConjugationEntry(
    group: 'Nhóm I (五段)',
    dictionary: '話す',
    reading: 'はなす',
    meaningVi: 'Nói chuyện',
    masu: '話します',
    te: '話して',
    nai: '話さない',
    ta: '話した',
    potential: '話せる',
    tipVi: 'Đuôi す → thể て đổi thành して, thể ない đổi sang さ + ない.',
  ),
  ConjugationEntry(
    group: 'Nhóm I (五段)',
    dictionary: '読む',
    reading: 'よむ',
    meaningVi: 'Đọc',
    masu: '読みます',
    te: '読んで',
    nai: '読まない',
    ta: '読んだ',
    potential: '読める',
    tipVi: 'Đuôi む・ぶ・ぬ → thể て/た biến âm thành んで/んだ.',
  ),
  ConjugationEntry(
    group: 'Nhóm I (五段)',
    dictionary: '待つ',
    reading: 'まつ',
    meaningVi: 'Chờ đợi',
    masu: '待ちます',
    te: '待って',
    nai: '待たない',
    ta: '待った',
    potential: '待てる',
    tipVi: 'Đuôi う・つ・る → thể て/た gấp đôi âm thành って/った.',
  ),
  ConjugationEntry(
    group: 'Nhóm I (五段)',
    dictionary: '行く',
    reading: 'いく',
    meaningVi: 'Đi',
    masu: '行きます',
    te: '行って',
    nai: '行かない',
    ta: '行った',
    potential: '行ける',
    tipVi: 'Ngoại lệ của đuôi く: thể て là 行って (không phải いいて).',
  ),
  ConjugationEntry(
    group: 'Nhóm II (一段)',
    dictionary: '食べる',
    reading: 'たべる',
    meaningVi: 'Ăn',
    masu: '食べます',
    te: '食べて',
    nai: '食べない',
    ta: '食べた',
    potential: '食べられる',
    tipVi: 'Nhóm II: bỏ る rồi ghép ます / て / ない / た / られる.',
  ),
  ConjugationEntry(
    group: 'Nhóm II (一段)',
    dictionary: '見る',
    reading: 'みる',
    meaningVi: 'Xem, nhìn',
    masu: '見ます',
    te: '見て',
    nai: '見ない',
    ta: '見た',
    potential: '見られる',
    tipVi: 'Thuộc Nhóm II (bỏ る + られる).',
  ),
  ConjugationEntry(
    group: 'Nhóm III (Bất quy tắc)',
    dictionary: 'する',
    reading: 'する',
    meaningVi: 'Làm',
    masu: 'します',
    te: 'して',
    nai: 'しない',
    ta: 'した',
    potential: 'できる',
    tipVi: 'Bất quy tắc: thể khả năng của する luôn là できる.',
  ),
  ConjugationEntry(
    group: 'Nhóm III (Bất quy tắc)',
    dictionary: '来る',
    reading: 'くる',
    meaningVi: 'Đến',
    masu: 'きます',
    te: 'きて',
    nai: 'こない',
    ta: 'きた',
    potential: 'こられる',
    tipVi: 'Biến âm đọc đặc biệt: kimasu / konai / korareru.',
  ),
];

class _ConjQuestion {
  const _ConjQuestion({
    required this.entry,
    required this.targetLabel,
    required this.answer,
    required this.options,
  });

  final ConjugationEntry entry;
  final String targetLabel;
  final String answer;
  final List<String> options;
}

class ConjugationTrainerScreen extends ConsumerStatefulWidget {
  const ConjugationTrainerScreen({super.key});

  @override
  ConsumerState<ConjugationTrainerScreen> createState() =>
      _ConjugationTrainerScreenState();
}

class _ConjugationTrainerScreenState
    extends ConsumerState<ConjugationTrainerScreen> {
  final _random = Random();
  bool _drillTab = true;
  late List<_ConjQuestion> _questions;
  int _idx = 0;
  String? _picked;
  int _score = 0;
  int _combo = 0;
  int _earnedXp = 0;

  @override
  void initState() {
    super.initState();
    _buildDrill();
  }

  void _buildDrill() {
    final targets = [
      (label: 'Thể て (Nối câu / Sai khiến nhẹ)', pick: (ConjugationEntry e) => e.te),
      (label: 'Thể ない (Phủ định ngắn)', pick: (ConjugationEntry e) => e.nai),
      (label: 'Thể た (Quá khứ ngắn / Kinh nghiệm)', pick: (ConjugationEntry e) => e.ta),
      (label: 'Thể khả năng (Có thể ~)', pick: (ConjugationEntry e) => e.potential),
    ];

    final pool = <({ConjugationEntry entry, String label, String answer})>[];
    for (final entry in kConjugationEntries) {
      for (final t in targets) {
        pool.add((entry: entry, label: t.label, answer: t.pick(entry)));
      }
    }
    pool.shuffle(_random);

    _questions = pool.take(8).map((item) {
      final distractors = <String>{
        item.entry.te,
        item.entry.nai,
        item.entry.ta,
        item.entry.potential,
        item.entry.masu,
      }..remove(item.answer);
      final opts = [item.answer, ...distractors.take(3)]..shuffle(_random);
      return _ConjQuestion(
        entry: item.entry,
        targetLabel: item.label,
        answer: item.answer,
        options: opts,
      );
    }).toList();

    _idx = 0;
    _picked = null;
    _score = 0;
    _combo = 0;
    _earnedXp = 0;
  }

  void _pickOption(String opt) {
    if (_picked != null) return;
    final q = _questions[_idx];
    setState(() => _picked = opt);
    ref.read(ttsServiceProvider).speak(q.answer);
    if (opt == q.answer) {
      HapticFeedback.lightImpact();
      final nextCombo = _combo + 1;
      final gain = 10 + min<int>(8, nextCombo * 2);
      setState(() {
        _score++;
        _combo = nextCombo;
        _earnedXp += gain;
      });
      ref.read(appSettingsProvider.notifier).addBonusXp(gain);
    } else {
      HapticFeedback.mediumImpact();
      setState(() => _combo = 0);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Chia thể Động từ (N5 → N4)')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
            child: Row(
              children: [
                Expanded(
                  child: ChoiceChip(
                    label: const Center(child: Text('Luyện tập (8 câu)')),
                    selected: _drillTab,
                    onSelected: (_) => setState(() => _drillTab = true),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ChoiceChip(
                    label: const Center(child: Text('Bảng tra 3 nhóm')),
                    selected: !_drillTab,
                    onSelected: (_) => setState(() => _drillTab = false),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: _drillTab ? _buildDrillBody(context) : _buildTableBody(context),
          ),
        ],
      ),
    );
  }

  Widget _buildDrillBody(BuildContext context) {
    if (_idx >= _questions.length) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: PremiumSurfaceCard(
            radius: 26,
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const HankoStamp(
                  text: '活用',
                  size: 62,
                  color: AppTheme.matchaGreen,
                ),
                const SizedBox(height: 14),
                Text(
                  'Hoàn thành: $_score / ${_questions.length}',
                  textAlign: TextAlign.center,
                  style: Theme.of(context)
                      .textTheme
                      .headlineSmall
                      ?.copyWith(fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 8),
                SoftBadge(label: '+$_earnedXp XP', color: AppTheme.warmAmber),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppTheme.sakuraAccent,
                    ),
                    onPressed: () => setState(_buildDrill),
                    icon: const Icon(Icons.refresh_rounded),
                    label: const Text('Luyện lượt mới'),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final q = _questions[_idx];
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Câu ${_idx + 1} / ${_questions.length}',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            SoftBadge(
              label: 'Điểm: $_score • +$_earnedXp XP',
              color: AppTheme.warmAmber,
            ),
          ],
        ),
        const SizedBox(height: 12),
        PremiumSurfaceCard(
          radius: 24,
          padding: const EdgeInsets.all(22),
          child: Column(
            children: [
              SoftBadge(
                label: '${q.entry.group} • ${q.entry.meaningVi}',
                color: AppTheme.primaryIndigo,
              ),
              const SizedBox(height: 12),
              Text(
                q.entry.dictionary,
                style: const TextStyle(fontSize: 40, fontWeight: FontWeight.w900),
              ),
              Text(
                '(${q.entry.reading}) — Thể ます: ${q.entry.masu}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
              Text(
                'Đổi sang: ${q.targetLabel}',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  color: AppTheme.sakuraAccent,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: 2,
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 2.3,
          children: q.options.map((opt) {
            final isAnswer = opt == q.answer;
            final isPicked = opt == _picked;
            Color? bg;
            Color? border;
            if (_picked != null) {
              if (isAnswer) {
                bg = AppTheme.matchaGreen.withValues(alpha: 0.14);
                border = AppTheme.matchaGreen;
              } else if (isPicked) {
                bg = AppTheme.sakuraAccent.withValues(alpha: 0.14);
                border = AppTheme.sakuraAccent;
              }
            }
            return InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: _picked == null ? () => _pickOption(opt) : null,
              child: Container(
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: bg ?? Theme.of(context).cardTheme.color,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: border ?? Theme.of(context).dividerColor,
                    width: border != null ? 1.8 : 1,
                  ),
                ),
                child: Text(
                  opt,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
        if (_picked != null) ...[
          const SizedBox(height: 14),
          PremiumSurfaceCard(
            radius: 16,
            padding: const EdgeInsets.all(14),
            child: Text('Mẹo: ${q.entry.tipVi}'),
          ),
          const SizedBox(height: 12),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppTheme.primaryIndigo,
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            onPressed: () => setState(() {
              _idx++;
              _picked = null;
            }),
            child: Text(
              _idx + 1 == _questions.length ? 'Xem tổng kết' : 'Câu tiếp theo',
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildTableBody(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      itemCount: kConjugationEntries.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final e = kConjugationEntries[index];
        return PremiumSurfaceCard(
          radius: 18,
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${e.dictionary} (${e.reading}) — ${e.meaningVi}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 15,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SoftBadge(label: e.group, color: AppTheme.primaryIndigo),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  SoftBadge(label: 'ます: ${e.masu}', color: AppTheme.primaryIndigo),
                  SoftBadge(label: 'て: ${e.te}', color: AppTheme.matchaGreen),
                  SoftBadge(label: 'ない: ${e.nai}', color: AppTheme.sakuraAccent),
                  SoftBadge(label: 'た: ${e.ta}', color: AppTheme.primaryIndigo),
                  SoftBadge(
                    label: 'Khả năng: ${e.potential}',
                    color: AppTheme.warmAmber,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Mẹo: ${e.tipVi}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        );
      },
    );
  }
}
