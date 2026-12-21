<?php

namespace Database\Factories;

use App\Models\Referent;
use App\Models\ReferentAccessToken;
use Illuminate\Database\Eloquent\Factories\Factory;

/** @extends Factory<ReferentAccessToken> */
class ReferentAccessTokenFactory extends Factory
{
    protected $model = ReferentAccessToken::class;

    public function definition(): array
    {
        return [
            'referent_id' => Referent::factory(),
            'name' => 'Jeton de test',
            'token_hash' => hash('sha256', fake()->uuid()),
            'expires_at' => now()->addDay(),
            'revoked_at' => null,
            'last_used_at' => null,
        ];
    }
}
