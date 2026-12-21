<?php

namespace Tests\Feature;

use App\Models\CaseFile;
use App\Models\ReferentAccessToken;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class ReferentCaseAccessTest extends TestCase
{
    use RefreshDatabase;

    private const REFERENT_TOKEN = 'referent-test-token-with-enough-entropy';

    public function test_referent_cases_require_a_bearer_token(): void
    {
        $response = $this->getJson('/api/v1/referent/cases');

        $response->assertUnauthorized();
    }

    public function test_referent_cases_reject_an_invalid_token(): void
    {
        $response = $this->withToken(str_repeat('x', 40))->getJson('/api/v1/referent/cases');

        $response->assertUnauthorized();
    }

    public function test_referent_cases_are_visible_with_a_valid_scoped_token(): void
    {
        $accessToken = $this->createAccessToken();
        $caseFile = CaseFile::factory()
            ->for($accessToken->referent->school)
            ->create();

        $response = $this->withToken(self::REFERENT_TOKEN)->getJson('/api/v1/referent/cases');

        $response->assertOk()
            ->assertJsonPath('data.0.id', $caseFile->id)
            ->assertJsonPath('data.0.voice_count', $caseFile->voice_count);
    }

    public function test_referent_does_not_see_cases_from_another_school_in_the_index(): void
    {
        $this->createAccessToken();
        CaseFile::factory()->create();

        $response = $this->withToken(self::REFERENT_TOKEN)->getJson('/api/v1/referent/cases');

        $response->assertOk()
            ->assertJsonCount(0, 'data');
    }

    public function test_referent_case_from_another_school_returns_not_found(): void
    {
        $this->createAccessToken();
        $foreignCaseFile = CaseFile::factory()->create();

        $response = $this->withToken(self::REFERENT_TOKEN)
            ->getJson('/api/v1/referent/cases/'.$foreignCaseFile->id);

        $response->assertNotFound();
    }

    public function test_referent_case_detail_includes_status_history(): void
    {
        $accessToken = $this->createAccessToken();
        $caseFile = CaseFile::factory()
            ->for($accessToken->referent->school)
            ->create();
        $caseFile->statusEvents()->create([
            'status' => 'new',
            'actor_label' => 'system',
        ]);

        $response = $this->withToken(self::REFERENT_TOKEN)
            ->getJson('/api/v1/referent/cases/'.$caseFile->id);

        $response->assertOk()
            ->assertJsonPath('data.id', $caseFile->id)
            ->assertJsonPath('data.status_events.0.status', 'new');
    }

    private function createAccessToken(): ReferentAccessToken
    {
        return ReferentAccessToken::factory()->create([
            'token_hash' => hash('sha256', self::REFERENT_TOKEN),
        ]);
    }
}
