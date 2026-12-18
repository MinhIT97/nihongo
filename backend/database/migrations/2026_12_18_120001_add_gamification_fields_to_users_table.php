<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('users', function (Blueprint $table): void {
            $table->unsignedInteger('bonus_xp')->default(0)->after('preferred_level');
            $table->unsignedTinyInteger('streak_freeze_count')->default(1)->after('bonus_xp');
        });
    }

    public function down(): void
    {
        Schema::table('users', function (Blueprint $table): void {
            $table->dropColumn(['bonus_xp', 'streak_freeze_count']);
        });
    }
};
