<?php

namespace Database\Factories;

use App\Models\EnrollmentCode;
use App\Models\School;
use Illuminate\Database\Eloquent\Factories\Factory;

/** @extends Factory<EnrollmentCode> */
class EnrollmentCodeFactory extends Factory
{
    protected $model = EnrollmentCode::class;

    public function definition(): array
    {
        return [
            'school_id' => School::factory(),
            'code_hash' => hash('sha256', fake()->uuid()),
            'label' => 'Code de test',
            'max_uses' => 1,
            'use_count' => 0,
            'expires_at' => now()->addDays(30),
            'revoked_at' => null,
        ];
    }
}
