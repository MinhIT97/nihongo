class JlptLevelMeta {
  const JlptLevelMeta({
    required this.code,
    required this.kanjiLabel,
    required this.titleVi,
    required this.subtitleVi,
  });

  final String code;
  final String kanjiLabel;
  final String titleVi;
  final String subtitleVi;
}

const List<JlptLevelMeta> kJlptLevels = [
  JlptLevelMeta(
    code: 'N5',
    kanjiLabel: '初級',
    titleVi: 'JLPT N5 • Sơ cấp',
    subtitleVi: 'Nền tảng giao tiếp cơ bản & 109 Kanji đầu tiên',
  ),
  JlptLevelMeta(
    code: 'N4',
    kanjiLabel: '初中',
    titleVi: 'JLPT N4 • Sơ trung cấp',
    subtitleVi: 'Hội thoại đời sống, kính ngữ cơ bản & mở rộng Kanji',
  ),
  JlptLevelMeta(
    code: 'N3',
    kanjiLabel: '中級',
    titleVi: 'JLPT N3 • Trung cấp',
    subtitleVi: 'Đọc hiểu văn bản, tin tức ngắn & hội thoại tự nhiên',
  ),
  JlptLevelMeta(
    code: 'N2',
    kanjiLabel: '準上',
    titleVi: 'JLPT N2 • Trung cao cấp',
    subtitleVi: 'Tiếng Nhật công sở, báo chí & văn phong trang trọng',
  ),
  JlptLevelMeta(
    code: 'N1',
    kanjiLabel: '上級',
    titleVi: 'JLPT N1 • Cao cấp',
    subtitleVi: 'Diễn đạt học thuật & đọc hiểu chuyên sâu',
  ),
];

String normalizeJlptLevel(String? raw) {
  switch (raw?.toUpperCase()) {
    case 'N4':
      return 'N4';
    case 'N3':
      return 'N3';
    case 'N2':
      return 'N2';
    case 'N1':
      return 'N1';
    default:
      return 'N5';
  }
}
