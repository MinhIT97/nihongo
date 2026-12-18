<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\Grammar;
use App\Models\Kana;
use App\Models\Kanji;
use App\Models\Vocabulary;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class ContentController extends Controller
{
    public function summary(): JsonResponse
    {
        return response()->json([
            'version' => '2026.12.18-n5-full',
            'counts' => [
                'kanas' => Kana::count(),
                'kanjis' => Kanji::count(),
                'vocabularies' => Vocabulary::count(),
                'grammars' => Grammar::count(),
            ],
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

        if ($request->filled('level')) {
            $query->where('jlpt_level', $request->string('level')->toString());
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

        if ($request->filled('level')) {
            $query->where('jlpt_level', $request->string('level')->toString());
        }
        if ($request->filled('topic')) {
            $query->where('topic', $request->string('topic')->toString());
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

        if ($request->filled('level')) {
            $query->where('jlpt_level', $request->string('level')->toString());
        }
        if ($request->filled('topic')) {
            $query->where('topic', $request->string('topic')->toString());
        }
        if ($request->filled('lesson')) {
            $query->where('lesson_number', $request->integer('lesson'));
        }
        if ($request->filled('topic')) {
            $query->where('topic', $request->string('topic')->toString());
        }

        return response()->json(['data' => $query->get()]);
    }

    public function bundle(): JsonResponse
    {
        return response()->json([
            'version' => '2026.12.18-n5-full',
            'kanas' => Kana::query()->orderBy('sort_order')->get(),
            'kanjis' => Kanji::query()->orderBy('sort_order')->get(),
            'vocabularies' => Vocabulary::query()->orderBy('sort_order')->get(),
            'grammars' => Grammar::query()->orderBy('sort_order')->get(),
        ]);
    }
}
