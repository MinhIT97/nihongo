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

    // Auth
    Route::post('/auth/register', [AuthController::class, 'register']);
    Route::post('/auth/login', [AuthController::class, 'login']);

    // Public learning content (supports initial seed & React Web browsing)
    Route::prefix('content')->group(function (): void {
        Route::get('/summary', [ContentController::class, 'summary']);
        Route::get('/kanas', [ContentController::class, 'kanas']);
        Route::get('/kanjis', [ContentController::class, 'kanjis']);
        Route::get('/vocabularies', [ContentController::class, 'vocabularies']);
        Route::get('/grammars', [ContentController::class, 'grammars']);
        Route::get('/bundle', [ContentController::class, 'bundle']);
    });

    // Protected user profile & offline-first SRS delta sync
    Route::middleware('auth:sanctum')->group(function (): void {
        Route::post('/auth/logout', [AuthController::class, 'logout']);
        Route::get('/auth/me', [AuthController::class, 'me']);
        Route::patch('/auth/me', [AuthController::class, 'updateProfile']);

        Route::prefix('srs')->group(function (): void {
            Route::get('/cards', [SrsSyncController::class, 'cards']);
            Route::post('/sync', [SrsSyncController::class, 'sync']);
            Route::get('/stats', [SrsSyncController::class, 'stats']);
        });
    });
});
