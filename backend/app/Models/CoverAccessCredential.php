<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

#[Fillable(['school_id', 'installation_id', 'code_hash'])]
class CoverAccessCredential extends Model
{
    use HasUuids;

    public function school(): BelongsTo
    {
        return $this->belongsTo(School::class);
    }
}
