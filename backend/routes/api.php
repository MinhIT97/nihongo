<?php

use App\Http\Controllers\Api\V1\AuthController;
use App\Http\Controllers\Api\V1\ContentController;
use App\Http\Controllers\Api\V1\SrsSyncController;
use Illuminate\Support\Facades\Route;

Route::prefix('v1')->group(function (): void {
    Route::get('/health', fn () => response()->json([
        'status' => 'ok',
        'service' => 'nihongo-flow-api',
        'timestamp' => now()->toIso8601String(),
    ]));

    Route::get('/app/version', fn () => response()->json([
        'latest_version' => config('app.mobile_latest_version', '1.0.1'),
        'min_version' => '1.0.0',
        'dataset_version' => ContentController::DATASET_VERSION,
    ]));

    // Auth
    Route::get('/auth/providers', [AuthController::class, 'providers']);
    Route::post('/auth/register', [AuthController::class, 'register'])->middleware('throttle:5,1');
    Route::post('/auth/login', [AuthController::class, 'login'])->middleware('throttle:5,1');
    Route::post('/auth/google', [AuthController::class, 'googleLogin'])->middleware('throttle:10,1');
    Route::post('/auth/password/email', [AuthController::class, 'sendPasswordResetLink'])->middleware('throttle:3,1');
    Route::post('/auth/password/reset', [AuthController::class, 'resetPassword'])->middleware('throttle:5,1');
    Route::get('/auth/verify-email/{id}/{hash}', [AuthController::class, 'verifyEmail'])
        ->middleware(['signed', 'throttle:6,1'])
        ->name('verification.verify');

    // Public learning content (supports initial seed & React Web browsing)
    Route::prefix('content')->group(function (): void {
        Route::get('/summary', [ContentController::class, 'summary']);
        Route::get('/kanas', [ContentController::class, 'kanas']);
        Route::get('/kanjis', [ContentController::class, 'kanjis']);
        Route::get('/vocabularies', [ContentController::class, 'vocabularies']);
        Route::get('/grammars', [ContentController::class, 'grammars']);
        Route::get('/dialogues', [ContentController::class, 'dialogues']);
        Route::get('/bundle', [ContentController::class, 'bundle']);
    });

    // Protected user profile & offline-first SRS delta sync
    Route::middleware('auth:sanctum')->group(function (): void {
        Route::post('/auth/session', [AuthController::class, 'exchangeSession']);
        Route::post('/auth/logout', [AuthController::class, 'logout']);
        Route::get('/auth/me', [AuthController::class, 'me']);
        Route::patch('/auth/me', [AuthController::class, 'updateProfile']);
        Route::post('/auth/email/verification-notification', [AuthController::class, 'sendVerificationLink'])
            ->middleware('throttle:6,1');
        Route::get('/auth/export', [AuthController::class, 'exportData'])->middleware('throttle:3,1');
        Route::delete('/auth/me', [AuthController::class, 'deleteAccount'])->middleware('throttle:5,1');

        Route::prefix('srs')->group(function (): void {
            Route::get('/cards', [SrsSyncController::class, 'cards']);
            Route::post('/sync', [SrsSyncController::class, 'sync'])->middleware('throttle:60,1');
            Route::get('/stats', [SrsSyncController::class, 'stats'])->middleware('throttle:120,1');
        });
    });
});
