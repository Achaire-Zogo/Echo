<?php

namespace Database\Factories;

use App\Enums\ReferentType;
use App\Models\Referent;
use App\Models\School;
use Illuminate\Database\Eloquent\Factories\Factory;

/** @extends Factory<Referent> */
class ReferentFactory extends Factory
{
    protected $model = Referent::class;

    public function definition(): array
    {
        return [
            'school_id' => School::factory(),
            'type' => ReferentType::SchoolReferent,
            'display_name' => 'Référent scolaire',
            'is_active' => true,
        ];
    }
}
