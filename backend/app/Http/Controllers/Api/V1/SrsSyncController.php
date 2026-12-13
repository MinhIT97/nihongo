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
            'cards' => ['sometimes', 'array'],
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

            'review_logs' => ['sometimes', 'array'],
            'review_logs.*.item_type' => ['required_with:review_logs', 'string', 'in:vocab,kanji,kana,grammar'],
            'review_logs.*.item_id' => ['required_with:review_logs', 'string', 'max:64'],
            'review_logs.*.rating' => ['required_with:review_logs', 'integer', 'min:1', 'max:4'],
            'review_logs.*.state_before' => ['required_with:review_logs', 'string', 'max:16'],
            'review_logs.*.state_after' => ['required_with:review_logs', 'string', 'max:16'],
            'review_logs.*.stability_after' => ['sometimes', 'numeric', 'min:0'],
            'review_logs.*.difficulty_after' => ['sometimes', 'numeric', 'min:0'],
            'review_logs.*.scheduled_days' => ['sometimes', 'integer', 'min:0'],
            'review_logs.*.client_log_uuid' => ['required_with:review_logs', 'string', 'max:64'],
            'review_logs.*.reviewed_at' => ['required_with:review_logs', 'date'],

            'daily_stats' => ['sometimes', 'array'],
            'daily_stats.*.study_date' => ['required_with:daily_stats', 'date_format:Y-m-d'],
            'daily_stats.*.reviews_count' => ['required_with:daily_stats', 'integer', 'min:0'],
            'daily_stats.*.new_cards_count' => ['sometimes', 'integer', 'min:0'],
            'daily_stats.*.correct_count' => ['sometimes', 'integer', 'min:0'],
            'daily_stats.*.study_seconds' => ['sometimes', 'integer', 'min:0'],
            'daily_stats.*.client_updated_at' => ['nullable', 'date'],
        ]);

        $user = $request->user();
        $acceptedCards = 0;
        $acceptedLogs = 0;
        $acceptedStats = 0;

        DB::transaction(function () use ($validated, $user, &$acceptedCards, &$acceptedLogs, &$acceptedStats): void {
            foreach ($validated['cards'] ?? [] as $cardData) {
                $incomingUpdatedAt = Carbon::parse($cardData['client_updated_at']);
                $existing = UserSrsCard::where('user_id', $user->id)
                    ->where('item_type', $cardData['item_type'])
                    ->where('item_id', $cardData['item_id'])
                    ->first();

                if (! $existing || ! $existing->client_updated_at || $incomingUpdatedAt->gte($existing->client_updated_at)) {
                    UserSrsCard::updateOrCreate(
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
                        'reviewed_at' => Carbon::parse($logData['reviewed_at']),
                    ]
                );

                if ($log->wasRecentlyCreated) {
                    $acceptedLogs++;
                }
            }

            foreach ($validated['daily_stats'] ?? [] as $statData) {
                $existingStat = DailyStat::where('user_id', $user->id)
                    ->where('study_date', $statData['study_date'])
                    ->first();

                $reviewsCount = max($existingStat?->reviews_count ?? 0, (int) $statData['reviews_count']);
                $newCardsCount = max($existingStat?->new_cards_count ?? 0, (int) ($statData['new_cards_count'] ?? 0));
                $correctCount = max($existingStat?->correct_count ?? 0, (int) ($statData['correct_count'] ?? 0));
                $studySeconds = max($existingStat?->study_seconds ?? 0, (int) ($statData['study_seconds'] ?? 0));

                DailyStat::updateOrCreate(
                    [
                        'user_id' => $user->id,
                        'study_date' => $statData['study_date'],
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
                $acceptedStats++;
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
        $user = $request->user();
        $now = now();
        $today = $now->toDateString();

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

        $streakDays = $this->calculateStreak($countsByDate);

        return response()->json([
            'daily_goal' => $user->daily_goal,
            'total_cards_started' => $totalStarted,
            'due_now' => $dueNow,
            'mastered_count' => $masteredCount,
            'today_reviews' => $countsByDate[$today] ?? 0,
            'streak_days' => $streakDays,
            'recent_days' => $recentStats->take(7)->values(),
        ]);
    }

    private function calculateStreak(array $countsByDate): int
    {
        $streak = 0;
        $cursor = today();

        if (($countsByDate[$cursor->toDateString()] ?? 0) === 0) {
            $cursor = today()->subDay();
        }

        while (($countsByDate[$cursor->toDateString()] ?? 0) > 0) {
            $streak++;
            $cursor = $cursor->subDay();
        }

        return $streak;
    }
}
