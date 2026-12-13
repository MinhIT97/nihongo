<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class DailyStat extends Model
{
    protected $guarded = [];

    protected function casts(): array
    {
        return [
            'study_date' => 'date:Y-m-d',
            'reviews_count' => 'integer',
            'new_cards_count' => 'integer',
            'correct_count' => 'integer',
            'study_seconds' => 'integer',
            'client_updated_at' => 'datetime',
        ];
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }
}
