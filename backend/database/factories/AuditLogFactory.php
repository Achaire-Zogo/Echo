<?php

namespace Database\Factories;

use App\Models\AuditLog;
use App\Models\School;
use Illuminate\Database\Eloquent\Factories\Factory;

/** @extends Factory<AuditLog> */
class AuditLogFactory extends Factory
{
    protected $model = AuditLog::class;

    public function definition(): array
    {
        $seed = fake()->uuid();
        $previousHash = hash('sha256', 'previous-'.$seed);

        return [
            'sequence' => fake()->unique()->numberBetween(1, 1000000),
            'school_id' => School::factory(),
            'event' => 'test.event',
            'context' => [],
            'previous_hash' => $previousHash,
            'entry_hash' => hash('sha256', $previousHash.$seed),
        ];
    }
}
