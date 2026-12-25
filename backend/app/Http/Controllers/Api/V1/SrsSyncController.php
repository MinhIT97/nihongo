<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\DailyStat;
use App\Models\ReviewLog;
use App\Models\UserSrsCard;
use Carbon\Carbon;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class SrsSyncController extends Controller
{
    public function cards(Request $request): JsonResponse
    {
        $query = UserSrsCard::query()->where('user_id', $request->user()->id);

        if ($request->filled('since')) {
            $since = Carbon::parse($request->string('since')->toString());
            $query->where('updated_at', '>=', $since);
        }

        return response()->json([
            'server_time' => now()->toIso8601String(),
            'cards' => $query->orderBy('id')->get(),
        ]);
    }

    public function sync(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'since' => ['nullable', 'date'],
            'cards' => ['sometimes', 'array', 'max:200'],
            'cards.*.item_type' => ['required_with:cards', 'string', 'in:vocab,kanji,kana,grammar'],
            'cards.*.item_id' => ['required_with:cards', 'string', 'max:64'],
            'cards.*.state' => ['required_with:cards', 'string', 'in:new,learning,review,relearning'],
            'cards.*.stability' => ['required_with:cards', 'numeric', 'min:0'],
            'cards.*.difficulty' => ['required_with:cards', 'numeric', 'min:0'],
            'cards.*.elapsed_days' => ['sometimes', 'integer', 'min:0'],
            'cards.*.scheduled_days' => ['sometimes', 'integer', 'min:0'],
            'cards.*.reps' => ['sometimes', 'integer', 'min:0'],
            'cards.*.lapses' => ['sometimes', 'integer', 'min:0'],
            'cards.*.due_at' => ['nullable', 'date'],
            'cards.*.last_reviewed_at' => ['nullable', 'date'],
            'cards.*.client_updated_at' => ['required_with:cards', 'date'],

            'review_logs' => ['sometimes', 'array', 'max:300'],
            'review_logs.*.item_type' => ['required_with:review_logs', 'string', 'in:vocab,kanji,kana,grammar'],
            'review_logs.*.item_id' => ['required_with:review_logs', 'string', 'max:64'],
            'review_logs.*.rating' => ['required_with:review_logs', 'integer', 'min:1', 'max:4'],
            'review_logs.*.state_before' => ['required_with:review_logs', 'string', 'max:16'],
            'review_logs.*.state_after' => ['required_with:review_logs', 'string', 'max:16'],
            'review_logs.*.stability_after' => ['sometimes', 'numeric', 'min:0'],
            'review_logs.*.difficulty_after' => ['sometimes', 'numeric', 'min:0'],
            'review_logs.*.scheduled_days' => ['sometimes', 'integer', 'min:0'],
            'review_logs.*.client_log_uuid' => ['required_with:review_logs', 'string', 'max:64'],
            'review_logs.*.study_date' => ['sometimes', 'date_format:Y-m-d'],
            'review_logs.*.reviewed_at' => ['required_with:review_logs', 'date'],

            'daily_stats' => ['sometimes', 'array', 'max:90'],
            'daily_stats.*.study_date' => ['required_with:daily_stats', 'date_format:Y-m-d'],
            'daily_stats.*.reviews_count' => ['required_with:daily_stats', 'integer', 'min:0'],
            'daily_stats.*.new_cards_count' => ['sometimes', 'integer', 'min:0'],
            'daily_stats.*.correct_count' => ['sometimes', 'integer', 'min:0'],
            'daily_stats.*.study_seconds' => ['sometimes', 'integer', 'min:0'],
            'daily_stats.*.client_updated_at' => ['nullable', 'date'],
            'bonus_xp' => ['sometimes', 'integer', 'min:0', 'max:10000000'],
        ], [
            'since.date' => 'Mốc thời gian đồng bộ không hợp lệ.',
            'cards.array' => 'Danh sách thẻ học không hợp lệ.',
            'cards.max' => 'Mỗi lần đồng bộ tối đa 200 thẻ.',
            'cards.*.item_type.in' => 'Loại thẻ học không hợp lệ.',
            'cards.*.state.in' => 'Trạng thái thẻ SRS không hợp lệ.',
            'cards.*.client_updated_at.required_with' => 'Thiếu thời gian cập nhật của thẻ học.',
            'review_logs.max' => 'Mỗi lần đồng bộ tối đa 300 lượt ôn.',
            'review_logs.*.rating.min' => 'Mức đánh giá không hợp lệ (1–4).',
            'review_logs.*.rating.max' => 'Mức đánh giá không hợp lệ (1–4).',
            'daily_stats.max' => 'Mỗi lần đồng bộ tối đa 90 ngày thống kê.',
            'daily_stats.*.study_date.date_format' => 'Định dạng ngày học phải là YYYY-MM-DD.',
            'bonus_xp.integer' => 'Điểm kinh nghiệm không hợp lệ.',
            'bonus_xp.min' => 'Điểm kinh nghiệm không được âm.',
            'bonus_xp.max' => 'Điểm kinh nghiệm vượt quá giới hạn cho phép.',
        ]);

        $user = $request->user();
        $acceptedCards = 0;
        $acceptedLogs = 0;
        $acceptedStats = 0;

        DB::transaction(function () use ($validated, $user, &$acceptedCards, &$acceptedLogs, &$acceptedStats): void {
            $incomingCards = $validated['cards'] ?? [];
            $existingCardsMap = [];
            if ($incomingCards !== []) {
                $itemIds = array_values(array_unique(array_column($incomingCards, 'item_id')));
                $existingCards = UserSrsCard::where('user_id', $user->id)
                    ->whereIn('item_id', $itemIds)
                    ->get();
                foreach ($existingCards as $card) {
                    $existingCardsMap[$card->item_type.':'.$card->item_id] = $card;
                }
            }

            foreach ($incomingCards as $cardData) {
                $incomingUpdatedAt = Carbon::parse($cardData['client_updated_at']);
                $mapKey = $cardData['item_type'].':'.$cardData['item_id'];
                $existing = $existingCardsMap[$mapKey] ?? null;

                if (! $existing || ! $existing->client_updated_at || $incomingUpdatedAt->gte($existing->client_updated_at)) {
                    $saved = UserSrsCard::updateOrCreate(
                        [
                            'user_id' => $user->id,
                            'item_type' => $cardData['item_type'],
                            'item_id' => $cardData['item_id'],
                        ],
                        [
                            'state' => $cardData['state'],
                            'stability' => $cardData['stability'],
                            'difficulty' => $cardData['difficulty'],
                            'elapsed_days' => $cardData['elapsed_days'] ?? 0,
                            'scheduled_days' => $cardData['scheduled_days'] ?? 0,
                            'reps' => $cardData['reps'] ?? 0,
                            'lapses' => $cardData['lapses'] ?? 0,
                            'due_at' => isset($cardData['due_at']) ? Carbon::parse($cardData['due_at']) : null,
                            'last_reviewed_at' => isset($cardData['last_reviewed_at'])
                                ? Carbon::parse($cardData['last_reviewed_at'])
                                : null,
                            'client_updated_at' => $incomingUpdatedAt,
                        ]
                    );
                    $existingCardsMap[$mapKey] = $saved;
                    $acceptedCards++;
                }
            }

            foreach ($validated['review_logs'] ?? [] as $logData) {
                $log = ReviewLog::firstOrCreate(
                    [
                        'user_id' => $user->id,
                        'client_log_uuid' => $logData['client_log_uuid'],
                    ],
                    [
                        'item_type' => $logData['item_type'],
                        'item_id' => $logData['item_id'],
                        'rating' => $logData['rating'],
                        'state_before' => $logData['state_before'],
                        'state_after' => $logData['state_after'],
                        'stability_after' => $logData['stability_after'] ?? 0,
                        'difficulty_after' => $logData['difficulty_after'] ?? 5.0,
                        'scheduled_days' => $logData['scheduled_days'] ?? 0,
                        'study_date' => $logData['study_date'] ?? Carbon::parse($logData['reviewed_at'])->toDateString(),
                        'reviewed_at' => Carbon::parse($logData['reviewed_at']),
                    ]
                );

                if ($log->wasRecentlyCreated) {
                    $acceptedLogs++;
                }
            }

            $incomingStats = $validated['daily_stats'] ?? [];
            $existingStatsMap = [];
            if ($incomingStats !== []) {
                $dates = array_values(array_unique(array_column($incomingStats, 'study_date')));
                $existingStats = DailyStat::where('user_id', $user->id)
                    ->whereIn('study_date', $dates)
                    ->get();
                foreach ($existingStats as $stat) {
                    $existingStatsMap[$stat->study_date->toDateString()] = $stat;
                }
            }

            foreach ($incomingStats as $statData) {
                $dateKey = $statData['study_date'];
                $existingStat = $existingStatsMap[$dateKey] ?? null;

                $reviewsCount = max($existingStat?->reviews_count ?? 0, (int) $statData['reviews_count']);
                $newCardsCount = max($existingStat?->new_cards_count ?? 0, (int) ($statData['new_cards_count'] ?? 0));
                $correctCount = max($existingStat?->correct_count ?? 0, (int) ($statData['correct_count'] ?? 0));
                $studySeconds = max($existingStat?->study_seconds ?? 0, (int) ($statData['study_seconds'] ?? 0));

                $savedStat = DailyStat::updateOrCreate(
                    [
                        'user_id' => $user->id,
                        'study_date' => $dateKey,
                    ],
                    [
                        'reviews_count' => $reviewsCount,
                        'new_cards_count' => $newCardsCount,
                        'correct_count' => $correctCount,
                        'study_seconds' => $studySeconds,
                        'client_updated_at' => isset($statData['client_updated_at'])
                            ? Carbon::parse($statData['client_updated_at'])
                            : now(),
                    ]
                );
                $existingStatsMap[$dateKey] = $savedStat;
                $acceptedStats++;
            }

            if (isset($validated['bonus_xp'])) {
                $incomingXp = (int) $validated['bonus_xp'];
                if ($incomingXp > (int) ($user->bonus_xp ?? 0)) {
                    $user->forceFill(['bonus_xp' => $incomingXp])->save();
                }
            }
        });

        $cardsQuery = UserSrsCard::where('user_id', $user->id);
        $statsQuery = DailyStat::where('user_id', $user->id);

        if (! empty($validated['since'])) {
            $since = Carbon::parse($validated['since']);
            $cardsQuery->where('updated_at', '>=', $since);
            $statsQuery->where('updated_at', '>=', $since);
        }

        return response()->json([
            'server_time' => now()->toIso8601String(),
            'bonus_xp' => (int) ($user->fresh()->bonus_xp ?? 0),
            'streak_freeze_count' => (int) ($user->fresh()->streak_freeze_count ?? 1),
            'accepted' => [
                'cards' => $acceptedCards,
                'review_logs' => $acceptedLogs,
                'daily_stats' => $acceptedStats,
            ],
            'cards' => $cardsQuery->orderBy('id')->get(),
            'daily_stats' => $statsQuery->orderByDesc('study_date')->limit(30)->get(),
        ]);
    }

    public function stats(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'today' => ['sometimes', 'date_format:Y-m-d'],
        ], [
            'today.date_format' => 'Định dạng ngày không hợp lệ (YYYY-MM-DD).',
        ]);
        $user = $request->user();
        $now = now();
        $today = Carbon::parse($validated['today'] ?? $now->toDateString());

        $totalStarted = UserSrsCard::where('user_id', $user->id)->count();
        $dueNow = UserSrsCard::where('user_id', $user->id)
            ->where(function ($q) use ($now): void {
                $q->whereNull('due_at')->orWhere('due_at', '<=', $now);
            })
            ->count();
        $masteredCount = UserSrsCard::where('user_id', $user->id)
            ->where('state', 'review')
            ->where('scheduled_days', '>=', 7)
            ->count();

        $recentStats = DailyStat::where('user_id', $user->id)
            ->orderByDesc('study_date')
            ->limit(60)
            ->get();

        $countsByDate = [];
        foreach ($recentStats as $stat) {
            $countsByDate[$stat->study_date->toDateString()] = $stat->reviews_count;
        }

        $reviewCounts = ReviewLog::query()
            ->where('user_id', $user->id)
            ->whereNotNull('study_date')
            ->selectRaw('study_date, COUNT(*) as reviews_count')
            ->groupBy('study_date')
            ->orderByDesc('study_date')
            ->limit(60)
            ->get();

        foreach ($reviewCounts as $reviewCount) {
            $dateKey = Carbon::parse($reviewCount->study_date)->toDateString();
            $countsByDate[$dateKey] = max($countsByDate[$dateKey] ?? 0, (int) $reviewCount->reviews_count);
        }

        $streakDays = $this->calculateStreak($countsByDate, $today);
        $recentDays = collect($countsByDate)
            ->sortKeysDesc()
            ->take(7)
            ->map(fn (int $reviewsCount, string $studyDate): array => [
                'study_date' => $studyDate,
                'reviews_count' => $reviewsCount,
            ])
            ->values();

        return response()->json([
            'daily_goal' => $user->daily_goal,
            'total_cards_started' => $totalStarted,
            'due_now' => $dueNow,
            'mastered_count' => $masteredCount,
            'today_reviews' => $countsByDate[$today->toDateString()] ?? 0,
            'streak_days' => $streakDays,
            'bonus_xp' => (int) ($user->bonus_xp ?? 0),
            'streak_freeze_count' => (int) ($user->streak_freeze_count ?? 1),
            'recent_days' => $recentDays,
        ]);
    }

    private function calculateStreak(array $countsByDate, Carbon $today): int
    {
        $streak = 0;
        $cursor = $today->copy();

        if (($countsByDate[$cursor->toDateString()] ?? 0) === 0) {
            $cursor->subDay();
        }

        while (($countsByDate[$cursor->toDateString()] ?? 0) > 0) {
            $streak++;
            $cursor = $cursor->subDay();
        }

        return $streak;
    }
}
