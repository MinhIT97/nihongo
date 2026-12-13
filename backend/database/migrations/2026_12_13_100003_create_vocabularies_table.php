<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('vocabularies', function (Blueprint $table): void {
            $table->string('id', 32)->primary();
            $table->unsignedSmallInteger('lesson_number')->default(1)->index();
            $table->string('topic', 128);
            $table->string('word', 128);
            $table->string('reading', 128);
            $table->string('romaji', 128);
            $table->string('meaning_vi', 255);
            $table->string('part_of_speech', 64);
            $table->string('jlpt_level', 8)->default('N5')->index();
            $table->json('kanji_refs')->nullable();
            $table->text('example_ja')->nullable();
            $table->text('example_furigana')->nullable();
            $table->text('example_vi')->nullable();
            $table->unsignedSmallInteger('sort_order')->default(0);
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('vocabularies');
    }
};
