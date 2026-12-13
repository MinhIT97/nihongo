<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class Kanji extends Model
{
    public $incrementing = false;

    protected $keyType = 'string';

    protected $guarded = [];

    protected function casts(): array
    {
        return [
            'on_yomi' => 'array',
            'kun_yomi' => 'array',
            'examples' => 'array',
            'stroke_count' => 'integer',
            'sort_order' => 'integer',
        ];
    }
}
