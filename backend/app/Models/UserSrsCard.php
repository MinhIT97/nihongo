<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class UserSrsCard extends Model
{
    protected $guarded = [];

    protected function casts(): array
    {
        return [
            'stability' => 'float',
            'difficulty' => 'float',
            'elapsed_days' => 'integer',
            'scheduled_days' => 'integer',
            'reps' => 'integer',
            'lapses' => 'integer',
            'due_at' => 'datetime',
            'last_reviewed_at' => 'datetime',
            'client_updated_at' => 'datetime',
        ];
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }
}
