<?php

namespace App\Models;

use Database\Factories\EnrollmentCodeFactory;
use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

#[Fillable([
    'school_id',
    'code_hash',
    'label',
    'max_uses',
    'use_count',
    'expires_at',
    'revoked_at',
])]
class EnrollmentCode extends Model
{
    /** @use HasFactory<EnrollmentCodeFactory> */
    use HasFactory, HasUuids;

    public function school(): BelongsTo
    {
        return $this->belongsTo(School::class);
    }

    public function isUsable(): bool
    {
        return $this->revoked_at === null
            && ($this->expires_at === null || $this->expires_at->isFuture())
            && $this->use_count < $this->max_uses;
    }

    protected function casts(): array
    {
        return [
            'max_uses' => 'integer',
            'use_count' => 'integer',
            'expires_at' => 'datetime',
            'revoked_at' => 'datetime',
        ];
    }
}
