<?php

namespace Database\Factories;

use App\Enums\CaseStatus;
use App\Enums\ReportUrgency;
use App\Models\CaseFile;
use App\Models\School;
use Illuminate\Database\Eloquent\Factories\Factory;

/** @extends Factory<CaseFile> */
class CaseFileFactory extends Factory
{
    protected $model = CaseFile::class;

    public function definition(): array
    {
        return [
            'school_id' => School::factory(),
            'correlation_fingerprint' => hash('sha256', fake()->uuid()),
            'status' => CaseStatus::New,
            'urgency_level' => ReportUrgency::Standard,
            'report_count' => 3,
            'opened_at' => now(),
        ];
    }
}
