<?php

namespace Tests\Feature;

use App\Models\Referent;
use App\Models\ReferentAccessToken;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Artisan;
use Tests\TestCase;

class CreateReferentAccessTokenTest extends TestCase
{
    use RefreshDatabase;

    public function test_command_creates_only_the_hash_of_a_referent_token(): void
    {
        $referent = Referent::factory()->create();

        $exitCode = Artisan::call('declic:create-referent-token', ['referent' => $referent->id]);
        $outputLines = array_values(array_filter(array_map('trim', explode("\n", Artisan::output()))));
        $plainToken = end($outputLines);

        $this->assertSame(0, $exitCode);
        $this->assertSame(64, strlen($plainToken));

        $token = $referent->accessTokens()->sole();

        $this->assertSame(hash('sha256', $plainToken), $token->token_hash);
        $this->assertNotSame($plainToken, $token->token_hash);
    }

    public function test_command_accepts_a_school_code_with_one_active_referent(): void
    {
        $referent = Referent::factory()->create();
        $referent->school->forceFill(['code' => 'LYC-REF'])->save();

        $exitCode = Artisan::call('declic:create-referent-token', ['referent' => 'LYC-REF']);

        $this->assertSame(0, $exitCode);
        $this->assertSame(1, $referent->accessTokens()->count());
    }

    public function test_command_fails_when_a_school_code_matches_multiple_active_referents(): void
    {
        $referent = Referent::factory()->create();
        Referent::factory()->create(['school_id' => $referent->school_id]);

        $exitCode = Artisan::call('declic:create-referent-token', [
            'referent' => $referent->school->code,
        ]);

        $this->assertSame(1, $exitCode);
        $this->assertSame(0, ReferentAccessToken::query()->count());
    }

    public function test_command_fails_when_the_referent_does_not_exist(): void
    {
        $this->artisan('declic:create-referent-token', ['referent' => fake()->uuid()])
            ->expectsOutputToContain('Référent introuvable')
            ->assertFailed();
    }
}
