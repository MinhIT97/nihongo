<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('kanjis', function (Blueprint $table): void {
            $table->string('id', 32)->primary();
            $table->string('character', 8)->unique();
            $table->string('han_viet', 64);
            $table->string('meaning_vi', 255);
            $table->json('on_yomi');
            $table->json('kun_yomi');
            $table->unsignedTinyInteger('stroke_count')->default(1);
            $table->string('radical', 16)->nullable();
            $table->string('jlpt_level', 8)->default('N5')->index();
            $table->text('mnemonic_vi')->nullable();
            $table->json('examples')->nullable();
            $table->unsignedSmallInteger('sort_order')->default(0);
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('kanjis');
    }
};
