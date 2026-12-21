<?php

namespace Tests\Feature;

use App\Models\CaseFile;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class ReferentCaseAccessTest extends TestCase
{
    use RefreshDatabase;

    public function test_referent_cases_require_a_bearer_token(): void
    {
        $response = $this->getJson('/api/v1/referent/cases');

        $response->assertUnauthorized();
    }

    public function test_referent_cases_reject_an_invalid_token(): void
    {
        config()->set('echo.referent_access_token', 'configured-secret');

        $response = $this->withToken('wrong-secret')->getJson('/api/v1/referent/cases');

        $response->assertUnauthorized();
    }

    public function test_referent_cases_are_visible_with_the_configured_token(): void
    {
        config()->set('echo.referent_access_token', 'configured-secret');
        $caseFile = CaseFile::factory()->create();

        $response = $this->withToken('configured-secret')->getJson('/api/v1/referent/cases');

        $response->assertOk()
            ->assertJsonPath('data.0.id', $caseFile->id)
            ->assertJsonPath('data.0.report_count', $caseFile->report_count);
    }

    public function test_referent_case_detail_includes_status_history(): void
    {
        config()->set('echo.referent_access_token', 'configured-secret');
        $caseFile = CaseFile::factory()->create();
        $caseFile->statusEvents()->create([
            'status' => 'new',
            'actor_label' => 'system',
        ]);

        $response = $this->withToken('configured-secret')
            ->getJson('/api/v1/referent/cases/'.$caseFile->id);

        $response->assertOk()
            ->assertJsonPath('data.id', $caseFile->id)
            ->assertJsonPath('data.status_events.0.status', 'new');
    }
}
