<?php

namespace App\Models;

use App\Enums\ReportStatus;
use App\Enums\ReportUrgency;
use Database\Factories\EncryptedReportFactory;
use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;

#[Fillable([
    'school_id',
    'anonymous_voice_key',
    'client_report_id',
    'encrypted_payload',
    'payload_nonce',
    'wrapped_keys',
    'correlation_fingerprint',
    'content_commitment',
    'urgency_level',
    'status',
    'client_created_at',
    'received_at',
    'threshold_reached_at',
])]
class EncryptedReport extends Model
{
    /** @use HasFactory<EncryptedReportFactory> */
    use HasFactory, HasUuids;

    public function school(): BelongsTo
    {
        return $this->belongsTo(School::class);
    }

    public function evidence(): HasMany
    {
        return $this->hasMany(ReportEvidence::class);
    }

    protected function casts(): array
    {
        return [
            'wrapped_keys' => 'array',
            'urgency_level' => ReportUrgency::class,
            'status' => ReportStatus::class,
            'client_created_at' => 'datetime',
            'received_at' => 'datetime',
            'threshold_reached_at' => 'datetime',
        ];
    }
}
