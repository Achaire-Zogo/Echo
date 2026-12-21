<?php

namespace Database\Factories;

use App\Models\School;
use Illuminate\Database\Eloquent\Factories\Factory;

/** @extends Factory<School> */
class SchoolFactory extends Factory
{
    protected $model = School::class;

    public function definition(): array
    {
        return [
            'name' => 'Lycée '.fake()->city(),
            'code' => fake()->unique()->bothify('LYC-####'),
            'testimony_threshold' => 3,
        ];
    }
}
