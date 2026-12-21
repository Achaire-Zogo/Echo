<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class ReferentCaseResource extends JsonResource
{
    /** @return array<string, mixed> */
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'school' => [
                'id' => $this->school->id,
                'name' => $this->school->name,
            ],
            'status' => $this->status->value,
            'urgency_level' => $this->urgency_level->value,
            'report_count' => $this->report_count,
            'opened_at' => $this->opened_at?->toIso8601String(),
            'status_events' => $this->whenLoaded('statusEvents', fn (): array => $this->statusEvents
                ->map(fn ($event): array => [
                    'status' => $event->status->value,
                    'actor_label' => $event->actor_label,
                    'created_at' => $event->created_at?->toIso8601String(),
                ])->all()),
        ];
    }
}
