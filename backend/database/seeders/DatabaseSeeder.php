<?php

namespace Database\Seeders;

use App\Models\User;
use Illuminate\Database\Console\Seeds\WithoutModelEvents;
use Illuminate\Database\Seeder;

class DatabaseSeeder extends Seeder
{
    use WithoutModelEvents;

    /**
     * Seed the application's database.
     */
    public function run(): void
    {
        $this->call(JapaneseDatasetSeeder::class);

        if (app()->environment(['local', 'testing'])) {
            User::query()->updateOrCreate(
                ['email' => 'demo@nihongoflow.local'],
                [
                    'name' => 'Học viên Demo',
                    'password' => 'password123',
                    'daily_goal' => 20,
                    'preferred_level' => 'N5',
                ]
            );
        }
    }
}
