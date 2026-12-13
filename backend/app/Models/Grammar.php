<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class Grammar extends Model
{
    public $incrementing = false;

    protected $keyType = 'string';

    protected $guarded = [];

    protected function casts(): array
    {
        return [
            'examples' => 'array',
            'lesson_number' => 'integer',
            'sort_order' => 'integer',
        ];
    }
}
