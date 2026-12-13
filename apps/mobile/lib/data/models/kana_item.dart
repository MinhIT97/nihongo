class KanaItem {
  const KanaItem({
    required this.id,
    required this.char,
    required this.romaji,
    required this.type,
    required this.category,
    required this.rowGroup,
    required this.strokeCount,
    this.mnemonic,
    this.exampleWord,
    this.exampleMeaning,
  });

  factory KanaItem.fromMap(Map<String, dynamic> map) {
    return KanaItem(
      id: map['id'] as String,
      char: map['char'] as String,
      romaji: map['romaji'] as String,
      type: map['type'] as String,
      category: map['category'] as String,
      rowGroup: map['row_group'] as String,
      strokeCount: (map['stroke_count'] as num?)?.toInt() ?? 1,
      mnemonic: map['mnemonic'] as String?,
      exampleWord: map['example_word'] as String?,
      exampleMeaning: map['example_meaning'] as String?,
    );
  }

  final String id;
  final String char;
  final String romaji;
  final String type; // hiragana | katakana
  final String category; // seion | dakuon | handakuon
  final String rowGroup;
  final int strokeCount;
  final String? mnemonic;
  final String? exampleWord;
  final String? exampleMeaning;
}
