<?php

namespace Tests\Feature;

use App\Models\ReferentKey;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class SchoolEncryptionKeyTest extends TestCase
{
    use RefreshDatabase;

    public function test_school_encryption_keys_returns_active_public_keys(): void
    {
        $key = ReferentKey::factory()->create();

        $response = $this->getJson('/api/v1/schools/'.$key->referent->school_id.'/encryption-keys');

        $response->assertOk()
            ->assertJsonPath('data.0.recipient_key_id', $key->id)
            ->assertJsonPath('data.0.algorithm', 'X25519')
            ->assertJsonPath('data.0.public_key', $key->public_key);
    }

    public function test_revoked_keys_are_not_returned(): void
    {
        $key = ReferentKey::factory()->create(['revoked_at' => now()]);

        $response = $this->getJson('/api/v1/schools/'.$key->referent->school_id.'/encryption-keys');

        $response->assertOk()
            ->assertJsonCount(0, 'data');
    }
}
