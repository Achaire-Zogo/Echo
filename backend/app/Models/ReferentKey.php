<?php

namespace App\Models;

use Database\Factories\ReferentKeyFactory;
use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

#[Fillable([
    'referent_id',
    'algorithm',
    'public_key',
    'key_version',
    'valid_from',
    'valid_until',
    'revoked_at',
])]
class ReferentKey extends Model
{
    /** @use HasFactory<ReferentKeyFactory> */
    use HasFactory, HasUuids;

    public function referent(): BelongsTo
    {
        return $this->belongsTo(Referent::class);
    }

    protected function casts(): array
    {
        return [
            'key_version' => 'integer',
            'valid_from' => 'datetime',
            'valid_until' => 'datetime',
            'revoked_at' => 'datetime',
        ];
    }
}
