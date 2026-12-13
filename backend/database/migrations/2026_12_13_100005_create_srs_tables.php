<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('user_srs_cards', function (Blueprint $table): void {
            $table->id();
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            $table->string('item_type', 32); // vocab | kanji | kana | grammar
            $table->string('item_id', 64);
            $table->string('state', 16)->default('new'); // new | learning | review | relearning
            $table->double('stability')->default(0);
            $table->double('difficulty')->default(5.0);
            $table->unsignedInteger('elapsed_days')->default(0);
            $table->unsignedInteger('scheduled_days')->default(0);
            $table->unsignedInteger('reps')->default(0);
            $table->unsignedInteger('lapses')->default(0);
            $table->timestamp('due_at')->nullable()->index();
            $table->timestamp('last_reviewed_at')->nullable();
            $table->timestamp('client_updated_at')->nullable();
            $table->timestamps();

            $table->unique(['user_id', 'item_type', 'item_id']);
            $table->index(['user_id', 'due_at']);
        });

        Schema::create('review_logs', function (Blueprint $table): void {
            $table->id();
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            $table->string('item_type', 32);
            $table->string('item_id', 64);
            $table->unsignedTinyInteger('rating'); // 1=Again, 2=Hard, 3=Good, 4=Easy
            $table->string('state_before', 16);
            $table->string('state_after', 16);
            $table->double('stability_after')->default(0);
            $table->double('difficulty_after')->default(5.0);
            $table->unsignedInteger('scheduled_days')->default(0);
            $table->string('client_log_uuid', 64)->nullable();
            $table->timestamp('reviewed_at');
            $table->timestamps();

            $table->unique(['user_id', 'client_log_uuid']);
            $table->index(['user_id', 'reviewed_at']);
        });

        Schema::create('daily_stats', function (Blueprint $table): void {
            $table->id();
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            $table->date('study_date');
            $table->unsignedInteger('reviews_count')->default(0);
            $table->unsignedInteger('new_cards_count')->default(0);
            $table->unsignedInteger('correct_count')->default(0);
            $table->unsignedInteger('study_seconds')->default(0);
            $table->timestamp('client_updated_at')->nullable();
            $table->timestamps();

            $table->unique(['user_id', 'study_date']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('daily_stats');
        Schema::dropIfExists('review_logs');
        Schema::dropIfExists('user_srs_cards');
    }
};
