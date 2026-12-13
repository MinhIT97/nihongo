<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class Vocabulary extends Model
{
    public $incrementing = false;

    protected $keyType = 'string';

    protected $guarded = [];

    protected function casts(): array
    {
        return [
            'kanji_refs' => 'array',
            'lesson_number' => 'integer',
            'sort_order' => 'integer',
        ];
    }
}
