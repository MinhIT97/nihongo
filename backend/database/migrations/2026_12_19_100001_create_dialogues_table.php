<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('dialogues', function (Blueprint $table): void {
            $table->string('id', 32)->primary();
            $table->unsignedSmallInteger('lesson_number')->default(1)->index();
            $table->string('topic', 120)->index();
            $table->string('title_vi', 255);
            $table->text('context_vi');
            $table->string('jlpt_level', 8)->default('N5')->index();
            $table->string('key_pattern', 255);
            $table->json('lines');
            $table->unsignedSmallInteger('sort_order')->default(0);
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('dialogues');
    }
};
