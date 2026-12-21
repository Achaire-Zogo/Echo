<?php

namespace App\Models;

use Database\Factories\ReferentAccessTokenFactory;
use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

#[Fillable([
    'referent_id',
    'name',
    'token_hash',
    'expires_at',
    'revoked_at',
    'last_used_at',
])]
class ReferentAccessToken extends Model
{
    /** @use HasFactory<ReferentAccessTokenFactory> */
    use HasFactory, HasUuids;

    public function referent(): BelongsTo
    {
        return $this->belongsTo(Referent::class);
    }

    protected function casts(): array
    {
        return [
            'expires_at' => 'datetime',
            'revoked_at' => 'datetime',
            'last_used_at' => 'datetime',
        ];
    }
}
