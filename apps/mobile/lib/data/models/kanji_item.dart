import 'dart:convert';

class KanjiExample {
  const KanjiExample({
    required this.word,
    required this.reading,
    required this.meaningVi,
  });

  factory KanjiExample.fromMap(Map<String, dynamic> map) {
    return KanjiExample(
      word: map['word'] as String? ?? '',
      reading: map['reading'] as String? ?? '',
      meaningVi: map['meaning_vi'] as String? ?? '',
    );
  }

  final String word;
  final String reading;
  final String meaningVi;
}

class KanjiItem {
  const KanjiItem({
    required this.id,
    required this.character,
    required this.hanViet,
    required this.meaningVi,
    required this.onYomi,
    required this.kunYomi,
    required this.strokeCount,
    required this.jlptLevel,
    this.topic,
    this.radical,
    this.mnemonicVi,
    this.examples = const [],
  });

  factory KanjiItem.fromMap(Map<String, dynamic> map) {
    return KanjiItem(
      id: map['id'] as String,
      character: map['character'] as String,
      hanViet: map['han_viet'] as String,
      meaningVi: map['meaning_vi'] as String,
      onYomi: _decodeStringList(map['on_yomi']),
      kunYomi: _decodeStringList(map['kun_yomi']),
      strokeCount: (map['stroke_count'] as num?)?.toInt() ?? 1,
      radical: map['radical'] as String?,
      jlptLevel: map['jlpt_level'] as String? ?? 'N5',
      topic: map['topic'] as String?,
      mnemonicVi: map['mnemonic_vi'] as String?,
      examples: _decodeExamples(map['examples']),
    );
  }

  final String id;
  final String character;
  final String hanViet;
  final String meaningVi;
  final List<String> onYomi;
  final List<String> kunYomi;
  final int strokeCount;
  final String? radical;
  final String jlptLevel;
  final String? topic;
  final String? mnemonicVi;
  final List<KanjiExample> examples;

  static List<String> _decodeStringList(dynamic raw) {
    if (raw is List) {
      return raw.map((e) => e.toString()).toList();
    }
    if (raw is String && raw.isNotEmpty) {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded.map((e) => e.toString()).toList();
    }
    return const [];
  }

  static List<KanjiExample> _decodeExamples(dynamic raw) {
    final list = raw is List
        ? raw
        : (raw is String && raw.isNotEmpty ? jsonDecode(raw) as List<dynamic> : const []);
    return list.map((e) => KanjiExample.fromMap(Map<String, dynamic>.from(e as Map))).toList();
  }
}
