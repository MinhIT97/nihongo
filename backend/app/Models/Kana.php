<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class Kana extends Model
{
    public $incrementing = false;

    protected $keyType = 'string';

    protected $guarded = [];

    protected function casts(): array
    {
        return [
            'stroke_count' => 'integer',
            'sort_order' => 'integer',
        ];
    }
}
