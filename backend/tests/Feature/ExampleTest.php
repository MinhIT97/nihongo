<?php

namespace Tests\Feature;

// use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class ExampleTest extends TestCase
{
    /**
     * A basic test example.
     */
    public function test_the_application_returns_a_successful_response(): void
    {
        $response = $this->get('/');

        $response->assertStatus(200);
    }

    public function test_legal_pages_return_html_with_required_google_play_info(): void
    {
        $this->get('/privacy')
            ->assertOk()
            ->assertSee('Chính sách quyền riêng tư', false)
            ->assertSee('com.nihongoflow.nihongo_flow', false)
            ->assertSee('/delete-account', false);

        $this->get('/delete-account')
            ->assertOk()
            ->assertSee('Xóa tài khoản', false)
            ->assertSee('com.nihongoflow.nihongo_flow', false)
            ->assertSee('/privacy', false);
    }
}
