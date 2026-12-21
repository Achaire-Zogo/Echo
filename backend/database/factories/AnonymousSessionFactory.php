<?php

namespace Database\Factories;

use App\Models\AnonymousSession;
use App\Models\School;
use Illuminate\Database\Eloquent\Factories\Factory;

/** @extends Factory<AnonymousSession> */
class AnonymousSessionFactory extends Factory
{
    protected $model = AnonymousSession::class;

    public function definition(): array
    {
        return [
            'school_id' => School::factory(),
            'token_hash' => hash('sha256', fake()->uuid()),
            'expires_at' => now()->addDay(),
            'revoked_at' => null,
            'last_used_at' => null,
        ];
    }
}
