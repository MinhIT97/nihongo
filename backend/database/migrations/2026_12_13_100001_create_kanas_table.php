<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('kanas', function (Blueprint $table): void {
            $table->string('id', 32)->primary();
            $table->string('char', 8);
            $table->string('romaji', 16);
            $table->string('type', 16)->index(); // hiragana | katakana
            $table->string('category', 24)->index(); // seion | dakuon | handakuon | yoon
            $table->string('row_group', 16);
            $table->unsignedTinyInteger('stroke_count')->default(1);
            $table->text('mnemonic')->nullable();
            $table->string('example_word', 64)->nullable();
            $table->string('example_meaning', 128)->nullable();
            $table->unsignedSmallInteger('sort_order')->default(0);
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('kanas');
    }
};
