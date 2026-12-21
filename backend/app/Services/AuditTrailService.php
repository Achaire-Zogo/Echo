<?php

namespace App\Services;

use App\Models\AuditLog;
use App\Models\School;
use Illuminate\Database\Eloquent\Model;

class AuditTrailService
{
    /** @param array<string, mixed> $context */
    public function record(
        string $event,
        ?School $school = null,
        ?Model $auditable = null,
        array $context = [],
    ): AuditLog {
        $previousEntry = AuditLog::query()
            ->orderByDesc('sequence')
            ->first(['sequence', 'entry_hash']);
        $sequence = ($previousEntry?->sequence ?? 0) + 1;
        $previousHash = $previousEntry?->entry_hash ?: str_repeat('0', 64);

        $createdAt = now();

        $canonicalEntry = json_encode([
            'sequence' => $sequence,
            'event' => $event,
            'school_id' => $school?->getKey(),
            'auditable_type' => $auditable?->getMorphClass(),
            'auditable_id' => $auditable?->getKey(),
            'context' => $context,
            'created_at' => $createdAt->toIso8601String(),
        ], JSON_UNESCAPED_SLASHES | JSON_UNESCAPED_UNICODE);

        return AuditLog::create([
            'sequence' => $sequence,
            'school_id' => $school?->getKey(),
            'auditable_type' => $auditable?->getMorphClass(),
            'auditable_id' => $auditable?->getKey(),
            'event' => $event,
            'context' => $context,
            'canonical_payload' => $canonicalEntry,
            'previous_hash' => $previousHash,
            'entry_hash' => hash('sha256', $previousHash.'|'.$canonicalEntry),
            'created_at' => $createdAt,
        ]);
    }

    public function verifyChain(): bool
    {
        $previousHash = str_repeat('0', 64);

        foreach (AuditLog::query()->orderBy('sequence')->cursor() as $entry) {
            if ($entry->previous_hash !== $previousHash) {
                return false;
            }

            if ($entry->entry_hash !== hash('sha256', $previousHash.'|'.$entry->canonical_payload)) {
                return false;
            }

            $previousHash = $entry->entry_hash;
        }

        return true;
    }
}
