<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\Dialogue;
use App\Models\Grammar;
use App\Models\Kana;
use App\Models\Kanji;
use App\Models\Vocabulary;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class ContentController extends Controller
{
    public const DATASET_VERSION = '2026.12.19-n5-n1';

    private const LEVELS = ['N5', 'N4', 'N3', 'N2', 'N1'];

    private function validateLevelParam(Request $request): ?string
    {
        $raw = $request->input('level');
        if ($raw !== null && is_string($raw)) {
            $trimmed = strtoupper(trim($raw));
            $request->merge(['level' => $trimmed === '' ? null : $trimmed]);
        }

        $validated = $request->validate([
            'level' => ['nullable', 'string', 'in:N5,N4,N3,N2,N1'],
        ], [
            'level.in' => 'Cấp độ JLPT không hợp lệ (chỉ hỗ trợ N5 đến N1).',
        ]);

        return $validated['level'] ?? null;
    }

    private function escapeLike(string $value): string
    {
        return addcslashes($value, '\\%_');
    }

    public function summary(): JsonResponse
    {
        $vocabByLevel = Vocabulary::query()
            ->selectRaw('jlpt_level, COUNT(*) as total')
            ->groupBy('jlpt_level')
            ->pluck('total', 'jlpt_level');
        $kanjiByLevel = Kanji::query()
            ->selectRaw('jlpt_level, COUNT(*) as total')
            ->groupBy('jlpt_level')
            ->pluck('total', 'jlpt_level');
        $grammarByLevel = Grammar::query()
            ->selectRaw('jlpt_level, COUNT(*) as total')
            ->groupBy('jlpt_level')
            ->pluck('total', 'jlpt_level');
        $dialogueByLevel = Dialogue::query()
            ->selectRaw('jlpt_level, COUNT(*) as total')
            ->groupBy('jlpt_level')
            ->pluck('total', 'jlpt_level');

        $levels = [];
        foreach (self::LEVELS as $lvl) {
            $v = (int) ($vocabByLevel[$lvl] ?? 0);
            $k = (int) ($kanjiByLevel[$lvl] ?? 0);
            $g = (int) ($grammarByLevel[$lvl] ?? 0);
            $d = (int) ($dialogueByLevel[$lvl] ?? 0);
            $levels[$lvl] = [
                'level' => $lvl,
                'pack_version' => self::DATASET_VERSION,
                'vocabularies' => $v,
                'kanjis' => $k,
                'grammars' => $g,
                'dialogues' => $d,
                'is_ready' => ($v + $k + $g + $d) > 0,
            ];
        }

        return response()->json([
            'version' => self::DATASET_VERSION,
            'counts' => [
                'kanas' => Kana::count(),
                'kanjis' => Kanji::count(),
                'vocabularies' => Vocabulary::count(),
                'grammars' => Grammar::count(),
                'dialogues' => Dialogue::count(),
            ],
            'levels' => $levels,
        ]);
    }

    public function kanas(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'type' => ['nullable', 'string', 'in:hiragana,katakana'],
            'category' => ['nullable', 'string', 'in:seion,dakuon,handakuon,yoon'],
        ], [
            'type.in' => 'Loại bảng chữ cái không hợp lệ (chỉ hỗ trợ hiragana hoặc katakana).',
            'category.in' => 'Nhóm chữ cái không hợp lệ.',
        ]);

        $query = Kana::query()->orderBy('sort_order');

        if (! empty($validated['type'])) {
            $query->where('type', $validated['type']);
        }
        if (! empty($validated['category'])) {
            $query->where('category', $validated['category']);
        }

        return response()->json(['data' => $query->get()]);
    }

    public function kanjis(Request $request): JsonResponse
    {
        $level = $this->validateLevelParam($request);
        $validated = $request->validate([
            'topic' => ['nullable', 'string', 'max:100'],
            'q' => ['nullable', 'string', 'max:100'],
        ], [
            'topic.max' => 'Tên chủ đề quá dài (tối đa 100 ký tự).',
            'q.max' => 'Từ khóa tìm kiếm quá dài (tối đa 100 ký tự).',
        ]);

        $query = Kanji::query()->orderBy('sort_order');

        if ($level !== null) {
            $query->where('jlpt_level', $level);
        }
        if (! empty($validated['topic'])) {
            $query->where('topic', trim($validated['topic']));
        }
        if (isset($validated['q']) && trim($validated['q']) !== '') {
            $q = '%'.$this->escapeLike(trim($validated['q'])).'%';
            $query->where(function ($sub) use ($q): void {
                $sub->where('character', 'like', $q)
                    ->orWhere('han_viet', 'like', $q)
                    ->orWhere('meaning_vi', 'like', $q);
            });
        }

        return response()->json(['data' => $query->get()]);
    }

    public function vocabularies(Request $request): JsonResponse
    {
        $level = $this->validateLevelParam($request);
        $validated = $request->validate([
            'lesson' => ['nullable', 'integer', 'min:1', 'max:200'],
            'topic' => ['nullable', 'string', 'max:100'],
            'q' => ['nullable', 'string', 'max:100'],
        ], [
            'lesson.integer' => 'Số bài học phải là số nguyên.',
            'lesson.min' => 'Số bài học phải lớn hơn 0.',
            'lesson.max' => 'Số bài học không hợp lệ.',
            'topic.max' => 'Tên chủ đề quá dài (tối đa 100 ký tự).',
            'q.max' => 'Từ khóa tìm kiếm quá dài (tối đa 100 ký tự).',
        ]);

        $query = Vocabulary::query()->orderBy('sort_order');

        if ($level !== null) {
            $query->where('jlpt_level', $level);
        }
        if (isset($validated['lesson'])) {
            $query->where('lesson_number', (int) $validated['lesson']);
        }
        if (! empty($validated['topic'])) {
            $query->where('topic', trim($validated['topic']));
        }
        if (isset($validated['q']) && trim($validated['q']) !== '') {
            $q = '%'.$this->escapeLike(trim($validated['q'])).'%';
            $query->where(function ($sub) use ($q): void {
                $sub->where('word', 'like', $q)
                    ->orWhere('reading', 'like', $q)
                    ->orWhere('romaji', 'like', $q)
                    ->orWhere('meaning_vi', 'like', $q);
            });
        }

        return response()->json(['data' => $query->get()]);
    }

    public function grammars(Request $request): JsonResponse
    {
        $level = $this->validateLevelParam($request);
        $validated = $request->validate([
            'lesson' => ['nullable', 'integer', 'min:1', 'max:200'],
            'topic' => ['nullable', 'string', 'max:100'],
        ], [
            'lesson.integer' => 'Số bài học phải là số nguyên.',
            'lesson.min' => 'Số bài học phải lớn hơn 0.',
            'lesson.max' => 'Số bài học không hợp lệ.',
            'topic.max' => 'Tên chủ đề quá dài (tối đa 100 ký tự).',
        ]);

        $query = Grammar::query()->orderBy('sort_order');

        if ($level !== null) {
            $query->where('jlpt_level', $level);
        }
        if (isset($validated['lesson'])) {
            $query->where('lesson_number', (int) $validated['lesson']);
        }
        if (! empty($validated['topic'])) {
            $query->where('topic', trim($validated['topic']));
        }

        return response()->json(['data' => $query->get()]);
    }

    public function dialogues(Request $request): JsonResponse
    {
        $level = $this->validateLevelParam($request);
        $validated = $request->validate([
            'lesson' => ['nullable', 'integer', 'min:1', 'max:200'],
            'topic' => ['nullable', 'string', 'max:100'],
        ], [
            'lesson.integer' => 'Số bài học phải là số nguyên.',
            'lesson.min' => 'Số bài học phải lớn hơn 0.',
            'lesson.max' => 'Số bài học không hợp lệ.',
            'topic.max' => 'Tên chủ đề quá dài (tối đa 100 ký tự).',
        ]);

        $query = Dialogue::query()->orderBy('sort_order');

        if ($level !== null) {
            $query->where('jlpt_level', $level);
        }
        if (isset($validated['lesson'])) {
            $query->where('lesson_number', (int) $validated['lesson']);
        }
        if (! empty($validated['topic'])) {
            $query->where('topic', trim($validated['topic']));
        }

        return response()->json(['data' => $query->get()]);
    }

    public function bundle(Request $request): JsonResponse
    {
        $level = $this->validateLevelParam($request);
        $includeKanas = $request->boolean('include_kanas', true);

        $kanjis = Kanji::query()->orderBy('sort_order');
        $vocabularies = Vocabulary::query()->orderBy('sort_order');
        $grammars = Grammar::query()->orderBy('sort_order');
        $dialogues = Dialogue::query()->orderBy('sort_order');

        if ($level !== null) {
            $kanjis->where('jlpt_level', $level);
            $vocabularies->where('jlpt_level', $level);
            $grammars->where('jlpt_level', $level);
            $dialogues->where('jlpt_level', $level);
        }

        return response()->json([
            'version' => self::DATASET_VERSION,
            'level' => $level ?? 'ALL',
            'kanas' => $includeKanas ? Kana::query()->orderBy('sort_order')->get() : [],
            'kanjis' => $kanjis->get(),
            'vocabularies' => $vocabularies->get(),
            'grammars' => $grammars->get(),
            'dialogues' => $dialogues->get(),
        ]);
    }
}
