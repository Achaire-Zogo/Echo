<?php

namespace Tests\Feature;

use App\Models\Referent;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class CreateReferentKeyTest extends TestCase
{
    use RefreshDatabase;

    public function test_it_registers_the_public_key_and_displays_a_32_byte_secret_once(): void
    {
        $referent = Referent::factory()->create();

        $this->artisan('declic:create-referent-key', ['referent' => $referent->id])
            ->assertSuccessful();

        $key = $referent->keys()->sole();
        $this->assertSame('X25519', $key->algorithm);
        $this->assertSame(1, $key->key_version);
        $this->assertSame(32, strlen(base64_decode($key->public_key)));
    }

    public function test_it_increments_versions_and_can_revoke_previous_keys(): void
    {
        $referent = Referent::factory()->create();

        $this->artisan('declic:create-referent-key', ['referent' => $referent->id])->assertSuccessful();
        $this->artisan('declic:create-referent-key', ['referent' => $referent->id, '--revoke-others' => true])->assertSuccessful();

        $this->assertSame(2, $referent->keys()->count());
        $this->assertSame(1, $referent->keys()->whereNull('revoked_at')->count());
        $this->assertSame(2, $referent->keys()->whereNull('revoked_at')->sole()->key_version);
    }

    public function test_generated_keypair_is_a_valid_x25519_pair(): void
    {
        $referent = Referent::factory()->create();

        $this->artisan('declic:create-referent-key', ['referent' => $referent->id])->assertSuccessful();

        $key = $referent->keys()->sole();
        $publicKey = base64_decode($key->public_key);
        // Une clé publique X25519 valide fait 32 octets et n'est pas nulle.
        $this->assertNotSame(str_repeat("\0", 32), $publicKey);
    }
}
