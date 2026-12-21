<?php

namespace Database\Factories;

use App\Enums\ReportStatus;
use App\Enums\ReportUrgency;
use App\Models\EncryptedReport;
use App\Models\School;
use Illuminate\Database\Eloquent\Factories\Factory;

/** @extends Factory<EncryptedReport> */
class EncryptedReportFactory extends Factory
{
    protected $model = EncryptedReport::class;

    public function definition(): array
    {
        $seed = fake()->uuid();

        return [
            'school_id' => School::factory(),
            'client_report_id' => fake()->uuid(),
            'encrypted_payload' => base64_encode(random_bytes(96)),
            'payload_nonce' => base64_encode(random_bytes(24)),
            'wrapped_keys' => [],
            'correlation_fingerprint' => hash('sha256', 'target-'.$seed),
            'content_commitment' => hash('sha256', 'content-'.$seed),
            'urgency_level' => ReportUrgency::Standard,
            'status' => ReportStatus::Sealed,
            'client_created_at' => now(),
            'received_at' => now(),
        ];
    }
}
