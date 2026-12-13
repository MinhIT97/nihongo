<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    /**
     * Run the migrations.
     */
    public function up(): void
    {
        Schema::table('review_logs', function (Blueprint $table) {
            $table->date('study_date')->nullable()->after('client_log_uuid');
        });

        DB::table('review_logs')
            ->whereNull('study_date')
            ->update(['study_date' => DB::raw('DATE(reviewed_at)')]);

        Schema::table('review_logs', function (Blueprint $table) {
            $table->index(['user_id', 'study_date']);
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::table('review_logs', function (Blueprint $table) {
            $table->dropIndex(['user_id', 'study_date']);
        });
        Schema::table('review_logs', function (Blueprint $table) {
            $table->dropColumn('study_date');
        });
    }
};
