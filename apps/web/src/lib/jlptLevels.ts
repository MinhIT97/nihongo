export type JlptLevel = 'N5' | 'N4' | 'N3' | 'N2' | 'N1';

export interface JlptLevelMeta {
  code: JlptLevel;
  kanjiLabel: string;
  titleVi: string;
  subtitleVi: string;
  accentHex: string;
}

export const JLPT_LEVELS: JlptLevelMeta[] = [
  {
    code: 'N5',
    kanjiLabel: '初級',
    titleVi: 'JLPT N5 • Sơ cấp',
    subtitleVi: 'Nền tảng giao tiếp cơ bản & 109 Kanji đầu tiên',
    accentHex: '#D94E41',
  },
  {
    code: 'N4',
    kanjiLabel: '初中',
    titleVi: 'JLPT N4 • Sơ trung cấp',
    subtitleVi: 'Hội thoại đời sống, kính ngữ cơ bản & 300 Kanji',
    accentHex: '#237A57',
  },
  {
    code: 'N3',
    kanjiLabel: '中級',
    titleVi: 'JLPT N3 • Trung cấp',
    subtitleVi: 'Đọc hiểu văn bản, tin tức ngắn & giao tiếp tự nhiên',
    accentHex: '#14213D',
  },
  {
    code: 'N2',
    kanjiLabel: '準上',
    titleVi: 'JLPT N2 • Trung cao cấp',
    subtitleVi: 'Tiếng Nhật công sở, báo chí & văn phong trang trọng',
    accentHex: '#E09F3E',
  },
  {
    code: 'N1',
    kanjiLabel: '上級',
    titleVi: 'JLPT N1 • Cao cấp',
    subtitleVi: 'Diễn đạt học thuật, sắc thái tinh tế & đọc hiểu chuyên sâu',
    accentHex: '#7C3AED',
  },
];

export function normalizeJlptLevel(raw?: string | null): JlptLevel {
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
