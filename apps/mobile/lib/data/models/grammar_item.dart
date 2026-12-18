import 'dart:convert';

class GrammarExample {
  const GrammarExample({
    required this.ja,
    required this.furigana,
    required this.vi,
    this.chunks = const [],
  });

  factory GrammarExample.fromMap(Map<String, dynamic> map) {
    final rawChunks = map['chunks'];
    final chunks = rawChunks is List
        ? rawChunks.map((e) => e.toString()).toList()
        : const <String>[];
    return GrammarExample(
      ja: map['ja'] as String? ?? '',
      furigana: map['furigana'] as String? ?? '',
      vi: map['vi'] as String? ?? '',
      chunks: chunks,
    );
  }

  final String ja;
  final String furigana;
  final String vi;
  final List<String> chunks;

  List<String> resolvedChunks() {
    if (chunks.length >= 2) return chunks;
    final matches = RegExp(r'.+?[はがをにへでとやも、。？]|.+').allMatches(ja);
    final parts = matches.map((m) => m.group(0)!).where((e) => e.isNotEmpty).toList();
    return parts.length >= 2 ? parts : ja.split('');
  }
}

class GrammarItem {
  const GrammarItem({
    required this.id,
    required this.lessonNumber,
    this.topic,
    required this.pattern,
    required this.titleVi,
    required this.formation,
    required this.explanationVi,
    required this.jlptLevel,
    this.examples = const [],
  });

  factory GrammarItem.fromMap(Map<String, dynamic> map) {
    final raw = map['examples'];
    final list = raw is List
        ? raw
        : (raw is String && raw.isNotEmpty ? jsonDecode(raw) as List<dynamic> : const []);

    return GrammarItem(
      id: map['id'] as String,
      lessonNumber: (map['lesson_number'] as num?)?.toInt() ?? 1,
      topic: map['topic'] as String?,
      pattern: map['pattern'] as String,
      titleVi: map['title_vi'] as String,
      formation: map['formation'] as String,
      explanationVi: map['explanation_vi'] as String,
      jlptLevel: map['jlpt_level'] as String? ?? 'N5',
      examples: list
          .map((e) => GrammarExample.fromMap(Map<String, dynamic>.from(e as Map)))
          .toList(),
    );
  }

  final String id;
  final int lessonNumber;
  final String? topic;
  final String pattern;
  final String titleVi;
  final String formation;
  final String explanationVi;
  final String jlptLevel;
  final List<GrammarExample> examples;
}
