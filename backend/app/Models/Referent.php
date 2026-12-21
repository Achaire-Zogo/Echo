<?php

namespace App\Models;

use App\Enums\ReferentType;
use Database\Factories\ReferentFactory;
use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;

#[Fillable(['school_id', 'type', 'display_name', 'is_active'])]
class Referent extends Model
{
    /** @use HasFactory<ReferentFactory> */
    use HasFactory, HasUuids;

    public function school(): BelongsTo
    {
        return $this->belongsTo(School::class);
    }

    public function keys(): HasMany
    {
        return $this->hasMany(ReferentKey::class);
    }

    public function accessTokens(): HasMany
    {
        return $this->hasMany(ReferentAccessToken::class);
    }

    protected function casts(): array
    {
        return [
            'type' => ReferentType::class,
            'is_active' => 'boolean',
        ];
    }
}
