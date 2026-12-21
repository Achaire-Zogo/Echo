<?php

namespace App\Models;

use App\Enums\CaseStatus;
use App\Enums\ReportUrgency;
use Database\Factories\CaseFileFactory;
use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;

#[Fillable([
    'school_id',
    'correlation_fingerprint',
    'status',
    'urgency_level',
    'report_count',
    'opened_at',
])]
class CaseFile extends Model
{
    /** @use HasFactory<CaseFileFactory> */
    use HasFactory, HasUuids;

    public function school(): BelongsTo
    {
        return $this->belongsTo(School::class);
    }

    public function statusEvents(): HasMany
    {
        return $this->hasMany(CaseStatusEvent::class);
    }

    protected function casts(): array
    {
        return [
            'status' => CaseStatus::class,
            'urgency_level' => ReportUrgency::class,
            'report_count' => 'integer',
            'opened_at' => 'datetime',
        ];
    }
}
