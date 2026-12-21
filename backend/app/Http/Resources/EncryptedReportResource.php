<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class EncryptedReportResource extends JsonResource
{
    /** @return array<string, mixed> */
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'client_report_id' => $this->client_report_id,
            'status' => $this->status->value,
            'urgency_level' => $this->urgency_level->value,
            'content_commitment' => $this->content_commitment,
            'received_at' => $this->received_at?->toIso8601String(),
            'threshold_reached_at' => $this->threshold_reached_at?->toIso8601String(),
        ];
    }
}
