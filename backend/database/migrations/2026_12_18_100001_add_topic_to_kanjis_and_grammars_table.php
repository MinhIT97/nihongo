<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('kanjis', function (Blueprint $table): void {
            $table->string('topic', 128)->nullable()->index()->after('jlpt_level');
        });

        Schema::table('grammars', function (Blueprint $table): void {
            $table->string('topic', 128)->nullable()->index()->after('lesson_number');
        });
    }

    public function down(): void
    {
        Schema::table('kanjis', function (Blueprint $table): void {
            $table->dropIndex(['topic']);
            $table->dropColumn('topic');
        });

        Schema::table('grammars', function (Blueprint $table): void {
            $table->dropIndex(['topic']);
            $table->dropColumn('topic');
        });
    }
};
