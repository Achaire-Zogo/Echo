<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Attributes\Hidden;
use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

#[Fillable(['school_id', 'installation_id', 'code_hash'])]
#[Hidden(['recovery_email', 'reset_code_hash'])]
class CoverAccessCredential extends Model
{
    use HasUuids;

    protected function casts(): array
    {
        return [
            'recovery_email' => 'encrypted',
            'recovery_email_set_at' => 'datetime',
            'reset_code_expires_at' => 'datetime',
            'reset_attempts' => 'integer',
        ];
    }

    public function school(): BelongsTo
    {
        return $this->belongsTo(School::class);
    }
}
