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

    private function normalizeLevel(?string $raw): ?string
    {
        if ($raw === null || trim($raw) === '') {
            return null;
        }
        $upper = strtoupper(trim($raw));

        return in_array($upper, self::LEVELS, true) ? $upper : null;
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
        $query = Kana::query()->orderBy('sort_order');

        if ($request->filled('type')) {
            $query->where('type', $request->string('type')->toString());
        }
        if ($request->filled('category')) {
            $query->where('category', $request->string('category')->toString());
        }

        return response()->json(['data' => $query->get()]);
    }

    public function kanjis(Request $request): JsonResponse
    {
        $query = Kanji::query()->orderBy('sort_order');

        if ($level = $this->normalizeLevel($request->input('level'))) {
            $query->where('jlpt_level', $level);
        }
        if ($request->filled('topic')) {
            $query->where('topic', $request->string('topic')->toString());
        }
        if ($request->filled('q')) {
            $q = '%'.$request->string('q')->toString().'%';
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
        $query = Vocabulary::query()->orderBy('sort_order');

        if ($level = $this->normalizeLevel($request->input('level'))) {
            $query->where('jlpt_level', $level);
        }
        if ($request->filled('lesson')) {
            $query->where('lesson_number', $request->integer('lesson'));
        }
        if ($request->filled('topic')) {
            $query->where('topic', $request->string('topic')->toString());
        }
        if ($request->filled('q')) {
            $q = '%'.$request->string('q')->toString().'%';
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
        $query = Grammar::query()->orderBy('sort_order');

        if ($level = $this->normalizeLevel($request->input('level'))) {
            $query->where('jlpt_level', $level);
        }
        if ($request->filled('lesson')) {
            $query->where('lesson_number', $request->integer('lesson'));
        }
        if ($request->filled('topic')) {
            $query->where('topic', $request->string('topic')->toString());
        }

        return response()->json(['data' => $query->get()]);
    }

    public function dialogues(Request $request): JsonResponse
    {
        $query = Dialogue::query()->orderBy('sort_order');

        if ($level = $this->normalizeLevel($request->input('level'))) {
            $query->where('jlpt_level', $level);
        }
        if ($request->filled('lesson')) {
            $query->where('lesson_number', $request->integer('lesson'));
        }
        if ($request->filled('topic')) {
            $query->where('topic', $request->string('topic')->toString());
        }

        return response()->json(['data' => $query->get()]);
    }

    public function bundle(Request $request): JsonResponse
    {
        $level = $this->normalizeLevel($request->input('level'));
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
