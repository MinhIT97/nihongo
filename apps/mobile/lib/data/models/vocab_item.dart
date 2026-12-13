import 'dart:convert';

class VocabItem {
  const VocabItem({
    required this.id,
    required this.lessonNumber,
    required this.topic,
    required this.word,
    required this.reading,
    required this.romaji,
    required this.meaningVi,
    required this.partOfSpeech,
    required this.jlptLevel,
    this.kanjiRefs = const [],
    this.exampleJa,
    this.exampleFurigana,
    this.exampleVi,
  });

  factory VocabItem.fromMap(Map<String, dynamic> map) {
    return VocabItem(
      id: map['id'] as String,
      lessonNumber: (map['lesson_number'] as num?)?.toInt() ?? 1,
      topic: map['topic'] as String? ?? '',
      word: map['word'] as String,
      reading: map['reading'] as String,
      romaji: map['romaji'] as String,
      meaningVi: map['meaning_vi'] as String,
      partOfSpeech: map['part_of_speech'] as String? ?? '',
      jlptLevel: map['jlpt_level'] as String? ?? 'N5',
      kanjiRefs: _decodeStringList(map['kanji_refs']),
      exampleJa: map['example_ja'] as String?,
      exampleFurigana: map['example_furigana'] as String?,
      exampleVi: map['example_vi'] as String?,
    );
  }

  final String id;
  final int lessonNumber;
  final String topic;
  final String word;
  final String reading;
  final String romaji;
  final String meaningVi;
  final String partOfSpeech;
  final String jlptLevel;
  final List<String> kanjiRefs;
  final String? exampleJa;
  final String? exampleFurigana;
  final String? exampleVi;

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
}
