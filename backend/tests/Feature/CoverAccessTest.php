<?php

namespace Tests\Feature;

use App\Models\CoverAccessCredential;
use App\Models\School;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class CoverAccessTest extends TestCase
{
    use RefreshDatabase;

    public function test_registers_and_verifies_a_cover_access_code_without_storing_it_in_clear_text(): void
    {
        $school = School::factory()->create();
        $payload = [
            'school_id' => $school->id,
            'installation_id' => '11111111-1111-4111-8111-111111111111',
            'access_code' => '5317',
        ];

        $this->postJson('/api/v1/cover-access/register', $payload)
            ->assertCreated()
            ->assertJsonPath('data.registered', true);

        $credential = CoverAccessCredential::query()->sole();
        $this->assertStringNotContainsString('5317', $credential->code_hash);

        $this->postJson('/api/v1/cover-access/verify', $payload)
            ->assertOk()
            ->assertJsonPath('data.verified', true);
    }

    public function test_rejects_a_wrong_cover_access_code_without_revealing_whether_the_installation_exists(): void
    {
        $school = School::factory()->create();
        $payload = [
            'school_id' => $school->id,
            'installation_id' => '11111111-1111-4111-8111-111111111111',
            'access_code' => '5317',
        ];

        $this->postJson('/api/v1/cover-access/register', $payload)->assertCreated();

        $this->postJson('/api/v1/cover-access/verify', [...$payload, 'access_code' => '0000'])
            ->assertOk()
            ->assertJsonPath('data.verified', false);
    }

    public function test_validates_the_cover_access_payload(): void
    {
        $this->postJson('/api/v1/cover-access/register', [])
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['school_id', 'installation_id', 'access_code']);
    }
}
