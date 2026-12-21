<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class ReportEvidenceResource extends JsonResource
{
    /** @return array<string, mixed> */
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'client_evidence_id' => $this->client_evidence_id,
            'media_type' => $this->media_type->value,
            'evidence_commitment' => $this->evidence_commitment,
            'size_bytes' => $this->size_bytes,
            'chunk_count' => $this->chunk_count,
            'created_at' => $this->created_at?->toIso8601String(),
        ];
    }
}
