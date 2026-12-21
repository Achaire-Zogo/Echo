<?php

namespace App\Models;

use App\Enums\EvidenceMediaType;
use Database\Factories\ReportEvidenceFactory;
use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

#[Fillable([
    'encrypted_report_id',
    'client_evidence_id',
    'media_type',
    'encrypted_metadata',
    'ciphertext_reference',
    'evidence_commitment',
    'size_bytes',
    'chunk_count',
])]
class ReportEvidence extends Model
{
    /** @use HasFactory<ReportEvidenceFactory> */
    use HasFactory, HasUuids;

    protected $table = 'report_evidence';

    public function encryptedReport(): BelongsTo
    {
        return $this->belongsTo(EncryptedReport::class);
    }

    protected function casts(): array
    {
        return [
            'media_type' => EvidenceMediaType::class,
            'size_bytes' => 'integer',
            'chunk_count' => 'integer',
        ];
    }
}
