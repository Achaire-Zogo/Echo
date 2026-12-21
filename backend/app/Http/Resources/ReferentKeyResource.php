<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class ReferentKeyResource extends JsonResource
{
    /** @return array<string, mixed> */
    public function toArray(Request $request): array
    {
        return [
            'recipient_key_id' => $this->id,
            'recipient_type' => $this->referent->type->value,
            'recipient_label' => $this->referent->display_name,
            'algorithm' => $this->algorithm,
            'public_key' => $this->public_key,
            'key_version' => $this->key_version,
            'valid_from' => $this->valid_from?->toIso8601String(),
            'valid_until' => $this->valid_until?->toIso8601String(),
        ];
    }
}
