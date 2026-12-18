import 'dart:convert';

import 'package:flutter/services.dart';

class DialogueLine {
  const DialogueLine({
    required this.speaker,
    required this.ja,
    required this.furigana,
    required this.vi,
  });

  factory DialogueLine.fromJson(Map<String, dynamic> map) {
    return DialogueLine(
      speaker: map['speaker'] as String? ?? '',
      ja: map['ja'] as String? ?? '',
      furigana: map['furigana'] as String? ?? '',
      vi: map['vi'] as String? ?? '',
    );
  }

  final String speaker;
  final String ja;
  final String furigana;
  final String vi;
}

class DialogueItem {
  const DialogueItem({
    required this.id,
    required this.lessonNumber,
    required this.topic,
    required this.titleVi,
    required this.contextVi,
    required this.jlptLevel,
    required this.keyPattern,
    required this.lines,
  });

  factory DialogueItem.fromJson(Map<String, dynamic> map) {
    final rawLines = map['lines'] as List<dynamic>? ?? const [];
    return DialogueItem(
      id: map['id'] as String,
      lessonNumber: (map['lesson_number'] as num?)?.toInt() ?? 1,
      topic: map['topic'] as String? ?? '',
      titleVi: map['title_vi'] as String? ?? '',
      contextVi: map['context_vi'] as String? ?? '',
      jlptLevel: map['jlpt_level'] as String? ?? 'N5',
      keyPattern: map['key_pattern'] as String? ?? '',
      lines: rawLines
          .map((e) => DialogueLine.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
    );
  }

  final String id;
  final int lessonNumber;
  final String topic;
  final String titleVi;
  final String contextVi;
  final String jlptLevel;
  final String keyPattern;
  final List<DialogueLine> lines;

  static Future<List<DialogueItem>> loadFromAssets([AssetBundle? bundle]) async {
    final loader = bundle ?? rootBundle;
    final raw = await loader.loadString('assets/datasets/dialogues_n5.json');
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .map((e) => DialogueItem.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }
}
