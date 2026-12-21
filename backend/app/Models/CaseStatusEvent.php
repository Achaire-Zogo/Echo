<?php

namespace App\Models;

use App\Enums\CaseStatus;
use Database\Factories\CaseStatusEventFactory;
use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

#[Fillable(['case_file_id', 'status', 'note_ciphertext', 'actor_label'])]
class CaseStatusEvent extends Model
{
    /** @use HasFactory<CaseStatusEventFactory> */
    use HasFactory, HasUuids;

    public const UPDATED_AT = null;

    public function caseFile(): BelongsTo
    {
        return $this->belongsTo(CaseFile::class);
    }

    protected function casts(): array
    {
        return [
            'status' => CaseStatus::class,
            'created_at' => 'datetime',
        ];
    }
}
