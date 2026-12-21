<?php

namespace Database\Factories;

use App\Models\Referent;
use App\Models\ReferentKey;
use Illuminate\Database\Eloquent\Factories\Factory;

/** @extends Factory<ReferentKey> */
class ReferentKeyFactory extends Factory
{
    protected $model = ReferentKey::class;

    public function definition(): array
    {
        return [
            'referent_id' => Referent::factory(),
            'algorithm' => 'X25519',
            'public_key' => base64_encode(random_bytes(32)),
            'key_version' => 1,
            'valid_from' => now()->subDay(),
            'valid_until' => now()->addYear(),
            'revoked_at' => null,
        ];
    }
}
