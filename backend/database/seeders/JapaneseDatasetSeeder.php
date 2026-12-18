<?php

namespace Database\Seeders;

use App\Models\Grammar;
use App\Models\Kana;
use App\Models\Kanji;
use App\Models\Vocabulary;
use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\File;

class JapaneseDatasetSeeder extends Seeder
{
    public function run(): void
    {
        $datasetDir = base_path('../datasets');

        $this->seedKanas("{$datasetDir}/kana.json");
        $this->seedKanjis("{$datasetDir}/kanji_n5.json");
        $this->seedVocabularies("{$datasetDir}/vocab_n5.json");
        $this->seedGrammars("{$datasetDir}/grammar_n5.json");
    }

    private function readJson(string $path): array
    {
        if (! File::exists($path)) {
            return [];
        }

        return json_decode(File::get($path), true, 512, JSON_THROW_ON_ERROR);
    }

    private function seedKanas(string $path): void
    {
        foreach ($this->readJson($path) as $index => $row) {
            Kana::updateOrCreate(
                ['id' => $row['id']],
                [
                    'char' => $row['char'],
                    'romaji' => $row['romaji'],
                    'type' => $row['type'],
                    'category' => $row['category'],
                    'row_group' => $row['row_group'],
                    'stroke_count' => $row['stroke_count'] ?? 1,
                    'mnemonic' => $row['mnemonic'] ?? null,
                    'example_word' => $row['example_word'] ?? null,
                    'example_meaning' => $row['example_meaning'] ?? null,
                    'sort_order' => $index + 1,
                ]
            );
        }
    }

    private function seedKanjis(string $path): void
    {
        foreach ($this->readJson($path) as $index => $row) {
            Kanji::updateOrCreate(
                ['id' => $row['id']],
                [
                    'character' => $row['character'],
                    'han_viet' => $row['han_viet'],
                    'meaning_vi' => $row['meaning_vi'],
                    'on_yomi' => $row['on_yomi'] ?? [],
                    'kun_yomi' => $row['kun_yomi'] ?? [],
                    'stroke_count' => $row['stroke_count'] ?? 1,
                    'radical' => $row['radical'] ?? null,
                    'jlpt_level' => $row['jlpt_level'] ?? 'N5',
                    'topic' => $row['topic'] ?? null,
                    'mnemonic_vi' => $row['mnemonic_vi'] ?? null,
                    'examples' => $row['examples'] ?? [],
                    'sort_order' => $index + 1,
                ]
            );
        }
    }

    private function seedVocabularies(string $path): void
    {
        foreach ($this->readJson($path) as $index => $row) {
            Vocabulary::updateOrCreate(
                ['id' => $row['id']],
                [
                    'lesson_number' => $row['lesson_number'] ?? 1,
                    'topic' => $row['topic'],
                    'word' => $row['word'],
                    'reading' => $row['reading'],
                    'romaji' => $row['romaji'],
                    'meaning_vi' => $row['meaning_vi'],
                    'part_of_speech' => $row['part_of_speech'],
                    'jlpt_level' => $row['jlpt_level'] ?? 'N5',
                    'kanji_refs' => $row['kanji_refs'] ?? [],
                    'example_ja' => $row['example_ja'] ?? null,
                    'example_furigana' => $row['example_furigana'] ?? null,
                    'example_vi' => $row['example_vi'] ?? null,
                    'sort_order' => $index + 1,
                ]
            );
        }
    }

    private function seedGrammars(string $path): void
    {
        foreach ($this->readJson($path) as $index => $row) {
            Grammar::updateOrCreate(
                ['id' => $row['id']],
                [
                    'lesson_number' => $row['lesson_number'] ?? 1,
                    'topic' => $row['topic'] ?? null,
                    'pattern' => $row['pattern'],
                    'title_vi' => $row['title_vi'],
                    'formation' => $row['formation'],
                    'explanation_vi' => $row['explanation_vi'],
                    'jlpt_level' => $row['jlpt_level'] ?? 'N5',
                    'examples' => $row['examples'] ?? [],
                    'sort_order' => $index + 1,
                ]
            );
        }
    }
}
