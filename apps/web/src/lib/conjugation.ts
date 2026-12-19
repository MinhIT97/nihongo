export interface ConjugationEntry {
  id: string;
  group: 'Nhóm I (五段)' | 'Nhóm II (一段)' | 'Nhóm III (Bất quy tắc)';
  dictionary: string;
  reading: string;
  meaningVi: string;
  masu: string;
  te: string;
  nai: string;
  ta: string;
  potential: string;
  tipVi: string;
}

export const CONJUGATION_ENTRIES: ConjugationEntry[] = [
  {
    id: 'conj_1',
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
  },
  {
    id: 'conj_2',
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
  },
  {
    id: 'conj_3',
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
  },
  {
    id: 'conj_4',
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
  },
  {
    id: 'conj_5',
    group: 'Nhóm I (五段)',
    dictionary: '行く',
    reading: 'いく',
    meaningVi: 'Đi',
    masu: '行きます',
    te: '行って',
    nai: '行かない',
    ta: '行った',
    potential: '行ける',
    tipVi: 'Ngoại lệ đặc biệt của đuôi く: thể て là 行って (không phải いいて).',
  },
  {
    id: 'conj_6',
    group: 'Nhóm I (五段)',
    dictionary: '飲む',
    reading: 'のむ',
    meaningVi: 'Uống',
    masu: '飲みます',
    te: '飲んで',
    nai: '飲まない',
    ta: '飲んだ',
    potential: '飲める',
    tipVi: 'Nhóm I đuôi む: thể khả năng đọc là のめる.',
  },
  {
    id: 'conj_7',
    group: 'Nhóm II (一段)',
    dictionary: '食べる',
    reading: 'たべる',
    meaningVi: 'Ăn',
    masu: '食べます',
    te: '食べて',
    nai: '食べない',
    ta: '食べた',
    potential: '食べられる',
    tipVi: 'Nhóm II: chỉ cần bỏ る rồi ghép ます / て / ない / た / られる.',
  },
  {
    id: 'conj_8',
    group: 'Nhóm II (一段)',
    dictionary: '見る',
    reading: 'みる',
    meaningVi: 'Xem, nhìn',
    masu: '見ます',
    te: '見て',
    nai: '見ない',
    ta: '見た',
    potential: '見られる',
    tipVi: 'Tuy có 2 âm tiết trước る nhưng thuộc nhóm II (bỏ る + られる).',
  },
  {
    id: 'conj_9',
    group: 'Nhóm II (一段)',
    dictionary: '覚える',
    reading: 'おぼえる',
    meaningVi: 'Ghi nhớ',
    masu: '覚えます',
    te: '覚えて',
    nai: '覚えない',
    ta: '覚えた',
    potential: '覚えられる',
    tipVi: 'Động từ kết thúc bằng âm e + る luôn thuộc Nhóm II.',
  },
  {
    id: 'conj_10',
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
  },
  {
    id: 'conj_11',
    group: 'Nhóm III (Bất quy tắc)',
    dictionary: '来る',
    reading: 'くる',
    meaningVi: 'Đến',
    masu: 'きます',
    te: 'きて',
    nai: 'こない',
    ta: 'きた',
    potential: 'こられる',
    tipVi: 'Lưu ý biến đổi âm đọc: ki-masu / ko-nai / ko-rareru.',
  },
];

export type ConjugationTarget = 'te' | 'nai' | 'ta' | 'potential';

export const CONJUGATION_LABELS: Record<ConjugationTarget, string> = {
  te: 'Thể て (Nối câu / Sai khiến nhẹ)',
  nai: 'Thể ない (Phủ định ngắn)',
  ta: 'Thể た (Quá khứ ngắn / Kinh nghiệm)',
  potential: 'Thể khả năng (Có thể ~)',
};

export interface ConjugationQuestion {
  entry: ConjugationEntry;
  target: ConjugationTarget;
  promptLabel: string;
  answer: string;
  options: string[];
}

export function buildConjugationDrill(count = 8): ConjugationQuestion[] {
  const targets: ConjugationTarget[] = ['te', 'nai', 'ta', 'potential'];
  const pool: Array<{ entry: ConjugationEntry; target: ConjugationTarget }> = [];
  for (const entry of CONJUGATION_ENTRIES) {
    for (const target of targets) {
      pool.push({ entry, target });
    }
  }
  const shuffled = [...pool].sort(() => Math.random() - 0.5).slice(0, count);
  return shuffled.map(({ entry, target }) => {
    const answer = entry[target];
    const distractors = [entry.te, entry.nai, entry.ta, entry.potential, entry.masu]
      .filter((form) => form !== answer)
      .concat(
        CONJUGATION_ENTRIES.filter((other) => other.id !== entry.id).map((other) => other[target])
      );
    const uniqueDistractors = Array.from(new Set(distractors))
      .sort(() => Math.random() - 0.5)
      .slice(0, 3);
    const options = [answer, ...uniqueDistractors].sort(() => Math.random() - 0.5);
    return {
      entry,
      target,
      promptLabel: CONJUGATION_LABELS[target],
      answer,
      options,
    };
  });
}
