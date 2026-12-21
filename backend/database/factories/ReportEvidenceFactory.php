<?php

namespace Database\Factories;

use App\Enums\EvidenceMediaType;
use App\Models\EncryptedReport;
use App\Models\ReportEvidence;
use Illuminate\Database\Eloquent\Factories\Factory;

/** @extends Factory<ReportEvidence> */
class ReportEvidenceFactory extends Factory
{
    protected $model = ReportEvidence::class;

    public function definition(): array
    {
        return [
            'encrypted_report_id' => EncryptedReport::factory(),
            'client_evidence_id' => fake()->uuid(),
            'media_type' => EvidenceMediaType::Audio,
            'encrypted_metadata' => base64_encode(random_bytes(64)),
            'ciphertext_reference' => 'evidence/'.fake()->uuid(),
            'evidence_commitment' => hash('sha256', fake()->uuid()),
            'size_bytes' => fake()->numberBetween(1024, 2_000_000),
            'chunk_count' => 1,
        ];
    }
}
