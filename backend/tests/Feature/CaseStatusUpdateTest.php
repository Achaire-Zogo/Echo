<?php

namespace Tests\Feature;

use App\Models\CaseFile;
use App\Models\ReferentAccessToken;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class CaseStatusUpdateTest extends TestCase
{
    use RefreshDatabase;

    private const REFERENT_TOKEN = 'referent-test-token-with-enough-entropy';

    public function test_referent_can_update_a_case_status_with_an_encrypted_note(): void
    {
        $accessToken = ReferentAccessToken::factory()->create([
            'token_hash' => hash('sha256', self::REFERENT_TOKEN),
        ]);
        $caseFile = CaseFile::factory()
            ->for($accessToken->referent->school)
            ->create(['status' => 'new']);

        $response = $this->withToken(self::REFERENT_TOKEN)->postJson(
            '/api/v1/referent/cases/'.$caseFile->id.'/status',
            [
                'status' => 'reviewing',
                'note_ciphertext' => base64_encode('opaque-note'),
            ],
        );

        $response->assertOk()
            ->assertJsonPath('data.status', 'reviewing')
            ->assertJsonPath('data.status_events.0.status', 'reviewing');

        $this->assertDatabaseHas('case_files', [
            'id' => $caseFile->id,
            'status' => 'reviewing',
        ]);
        $this->assertDatabaseHas('case_status_events', [
            'case_file_id' => $caseFile->id,
            'status' => 'reviewing',
            'actor_label' => 'referent',
        ]);
        $this->assertDatabaseHas('audit_logs', [
            'event' => 'case_status.changed',
        ]);
    }

    public function test_case_status_update_rejects_an_unknown_status(): void
    {
        $accessToken = ReferentAccessToken::factory()->create([
            'token_hash' => hash('sha256', self::REFERENT_TOKEN),
        ]);
        $caseFile = CaseFile::factory()
            ->for($accessToken->referent->school)
            ->create();

        $response = $this->withToken(self::REFERENT_TOKEN)->postJson(
            '/api/v1/referent/cases/'.$caseFile->id.'/status',
            ['status' => 'unknown'],
        );

        $response->assertUnprocessable()
            ->assertJsonValidationErrors(['status']);
    }

    public function test_referent_cannot_update_a_case_from_another_school(): void
    {
        ReferentAccessToken::factory()->create([
            'token_hash' => hash('sha256', self::REFERENT_TOKEN),
        ]);
        $foreignCaseFile = CaseFile::factory()->create();

        $response = $this->withToken(self::REFERENT_TOKEN)->postJson(
            '/api/v1/referent/cases/'.$foreignCaseFile->id.'/status',
            ['status' => 'reviewing'],
        );

        $response->assertNotFound();
        $this->assertDatabaseMissing('case_status_events', [
            'case_file_id' => $foreignCaseFile->id,
            'status' => 'reviewing',
        ]);
    }
}
