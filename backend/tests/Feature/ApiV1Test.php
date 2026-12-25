<?php

namespace Tests\Feature;

use Database\Seeders\JapaneseDatasetSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Http;
use Tests\TestCase;

class ApiV1Test extends TestCase
{
    use RefreshDatabase;

    public function test_health_and_content_endpoints_return_seeded_japanese_data(): void
    {
        $this->seed(JapaneseDatasetSeeder::class);

        $this->getJson('/api/v1/health')
            ->assertOk()
            ->assertJsonPath('status', 'ok');

        $this->getJson('/api/v1/app/version')
            ->assertOk()
            ->assertJsonPath('latest_version', '1.0.1')
            ->assertJsonPath('dataset_version', '2026.12.19-n5-n1');

        $this->getJson('/api/v1/content/summary')
            ->assertOk()
            ->assertJsonPath('counts.kanas', 208)
            ->assertJsonPath('counts.kanjis', 229)
            ->assertJsonPath('counts.vocabularies', 439)
            ->assertJsonPath('counts.grammars', 99)
            ->assertJsonPath('counts.dialogues', 28)
            ->assertJsonPath('levels.N5.vocabularies', 199)
            ->assertJsonPath('levels.N5.is_ready', true)
            ->assertJsonPath('levels.N4.vocabularies', 60)
            ->assertJsonPath('levels.N4.kanjis', 30)
            ->assertJsonPath('levels.N4.grammars', 16)
            ->assertJsonPath('levels.N4.dialogues', 4)
            ->assertJsonPath('levels.N4.is_ready', true)
            ->assertJsonPath('levels.N3.is_ready', true)
            ->assertJsonPath('levels.N2.is_ready', true)
            ->assertJsonPath('levels.N1.vocabularies', 60)
            ->assertJsonPath('levels.N1.is_ready', true);

        $this->getJson('/api/v1/content/dialogues?level=N1')
            ->assertOk()
            ->assertJsonCount(4, 'data');

        $this->getJson('/api/v1/content/bundle?level=N2&include_kanas=0')
            ->assertOk()
            ->assertJsonPath('level', 'N2')
            ->assertJsonCount(0, 'kanas')
            ->assertJsonCount(60, 'vocabularies')
            ->assertJsonCount(30, 'kanjis')
            ->assertJsonCount(16, 'grammars')
            ->assertJsonCount(4, 'dialogues');

        $this->getJson('/api/v1/content/kanas?type=hiragana&category=seion')
            ->assertOk()
            ->assertJsonCount(46, 'data');

        $this->getJson('/api/v1/content/kanas?type=hiragana&category=yoon')
            ->assertOk()
            ->assertJsonCount(33, 'data');

        $this->getJson('/api/v1/content/vocabularies?q=先生')
            ->assertOk()
            ->assertJsonPath('data.0.reading', 'せんせい');

        $this->getJson('/api/v1/content/kanjis?topic='.urlencode('Số đếm & Tiền tệ'))
            ->assertOk()
            ->assertJsonCount(15, 'data');
    }

    public function test_auth_and_srs_sync_are_idempotent_and_update_stats(): void
    {
        $registerResponse = $this->postJson('/api/v1/auth/register', [
            'name' => 'Minh',
            'email' => 'minh@example.com',
            'password' => 'secret123',
            'daily_goal' => 25,
        ])->assertCreated();

        $token = $registerResponse->json('token');

        $this->withToken($token)
            ->getJson('/api/v1/auth/me')
            ->assertOk()
            ->assertJsonPath('user.daily_goal', 25);

        $today = now()->toDateString();
        $payload = [
            'cards' => [
                [
                    'item_type' => 'vocab',
                    'item_id' => 'voc_1',
                    'state' => 'review',
                    'stability' => 8.5,
                    'difficulty' => 4.2,
                    'elapsed_days' => 1,
                    'scheduled_days' => 9,
                    'reps' => 2,
                    'lapses' => 0,
                    'due_at' => now()->addDays(9)->toIso8601String(),
                    'last_reviewed_at' => now()->toIso8601String(),
                    'client_updated_at' => now()->toIso8601String(),
                ],
            ],
            'review_logs' => [
                [
                    'item_type' => 'vocab',
                    'item_id' => 'voc_1',
                    'rating' => 3,
                    'state_before' => 'learning',
                    'state_after' => 'review',
                    'stability_after' => 8.5,
                    'difficulty_after' => 4.2,
                    'scheduled_days' => 9,
                    'client_log_uuid' => 'uuid-log-001',
                    'reviewed_at' => now()->toIso8601String(),
                ],
            ],
            'daily_stats' => [
                [
                    'study_date' => $today,
                    'reviews_count' => 12,
                    'new_cards_count' => 5,
                    'correct_count' => 11,
                    'study_seconds' => 300,
                    'client_updated_at' => now()->toIso8601String(),
                ],
            ],
            'bonus_xp' => 145,
        ];

        $this->withToken($token)
            ->postJson('/api/v1/srs/sync', $payload)
            ->assertOk()
            ->assertJsonPath('bonus_xp', 145)
            ->assertJsonPath('accepted.cards', 1)
            ->assertJsonPath('accepted.review_logs', 1)
            ->assertJsonPath('accepted.daily_stats', 1);

        // Re-sending the same review_log UUID must be idempotent, and lower bonus_xp must not downgrade XP
        $lowerXpPayload = array_merge($payload, ['bonus_xp' => 20]);
        $this->withToken($token)
            ->postJson('/api/v1/srs/sync', $lowerXpPayload)
            ->assertOk()
            ->assertJsonPath('bonus_xp', 145)
            ->assertJsonPath('accepted.review_logs', 0);

        $this->withToken($token)
            ->getJson('/api/v1/srs/stats')
            ->assertOk()
            ->assertJsonPath('total_cards_started', 1)
            ->assertJsonPath('mastered_count', 1)
            ->assertJsonPath('today_reviews', 12)
            ->assertJsonPath('streak_days', 1)
            ->assertJsonPath('bonus_xp', 145);
    }

    public function test_google_login_verifies_id_token_and_creates_sanctum_session(): void
    {
        config([
            'services.google.client_id' => 'test-web-client-id.apps.googleusercontent.com',
            'services.google.allowed_client_ids' => ['test-web-client-id.apps.googleusercontent.com'],
        ]);

        $this->getJson('/api/v1/auth/providers')
            ->assertOk()
            ->assertJsonPath('google_enabled', true)
            ->assertJsonPath('google_client_id', 'test-web-client-id.apps.googleusercontent.com');

        Http::fake([
            'https://oauth2.googleapis.com/tokeninfo*' => Http::sequence()
                ->push([
                    'aud' => 'test-web-client-id.apps.googleusercontent.com',
                    'iss' => 'https://accounts.google.com',
                    'sub' => 'google-sub-123',
                    'email' => 'sakura@gmail.com',
                    'email_verified' => 'true',
                    'name' => 'Sakura Tanaka',
                    'picture' => 'https://example.com/avatar.png',
                ], 200)
                ->push([
                    'aud' => 'wrong-client-id',
                    'iss' => 'https://accounts.google.com',
                    'sub' => 'google-sub-999',
                    'email' => 'evil@gmail.com',
                    'email_verified' => 'true',
                ], 200),
        ]);

        $res = $this->postJson('/api/v1/auth/google', [
            'id_token' => 'valid-google-token',
            'device_name' => 'react-web',
        ])->assertOk();

        $res->assertJsonPath('user.email', 'sakura@gmail.com')
            ->assertJsonPath('user.avatar_url', 'https://example.com/avatar.png');

        $this->assertNotEmpty($res->json('token'));

        // Wrong audience must be rejected
        $this->postJson('/api/v1/auth/google', [
            'id_token' => 'wrong-aud-token',
        ])->assertUnauthorized();
    }

    public function test_validation_returns_accurate_vietnamese_errors_and_normalizes_email(): void
    {
        $this->postJson('/api/v1/auth/register', [
            'name' => 'A',
            'email' => 'not-an-email',
            'password' => '123456',
        ])
            ->assertStatus(422)
            ->assertJsonPath('errors.name.0', 'Họ và tên cần tối thiểu 2 ký tự.')
            ->assertJsonPath('errors.email.0', 'Địa chỉ email không đúng định dạng.')
            ->assertJsonPath('errors.password.0', 'Mật khẩu cần tối thiểu 8 ký tự.');

        $this->postJson('/api/v1/auth/register', [
            'name' => '  Minh Nguyen  ',
            'email' => '  MINH@EXAMPLE.COM  ',
            'password' => 'secret123',
        ])
            ->assertCreated()
            ->assertJsonPath('user.name', 'Minh Nguyen')
            ->assertJsonPath('user.email', 'minh@example.com');

        $this->postJson('/api/v1/auth/register', [
            'name' => 'Minh 2',
            'email' => 'minh@example.com',
            'password' => 'secret123',
        ])
            ->assertStatus(422)
            ->assertJsonPath('errors.email.0', 'Email này đã được đăng ký. Vui lòng đăng nhập hoặc dùng email khác.');

        $this->postJson('/api/v1/auth/password/reset', [
            'token' => 'fake-token',
            'email' => 'minh@example.com',
            'password' => 'newpass123',
            'password_confirmation' => 'mismatch123',
        ])
            ->assertStatus(422)
            ->assertJsonPath('errors.password.0', 'Mật khẩu xác nhận không khớp.');

        $this->getJson('/api/v1/content/vocabularies?level=N9')
            ->assertStatus(422)
            ->assertJsonPath('errors.level.0', 'Cấp độ JLPT không hợp lệ (chỉ hỗ trợ N5 đến N1).');
    }
}
