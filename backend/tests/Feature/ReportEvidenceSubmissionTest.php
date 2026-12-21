<?php

namespace Tests\Feature;

use App\Models\AnonymousSession;
use App\Models\EncryptedReport;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Str;
use Illuminate\Testing\TestResponse;
use Tests\TestCase;

class ReportEvidenceSubmissionTest extends TestCase
{
    use RefreshDatabase;

    private const ANONYMOUS_TOKEN = 'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb';

    public function test_valid_encrypted_evidence_is_attached_to_a_report(): void
    {
        $report = EncryptedReport::factory()->create();
        $this->authenticateAnonymouslyFor($report);
        $payload = $this->validEvidencePayload();

        $response = $this->postEvidence($report, $payload);

        $response->assertCreated()
            ->assertJsonPath('data.client_evidence_id', $payload['client_evidence_id'])
            ->assertJsonPath('data.media_type', 'audio');

        $this->assertDatabaseHas('report_evidence', [
            'encrypted_report_id' => $report->id,
            'client_evidence_id' => $payload['client_evidence_id'],
            'evidence_commitment' => $payload['evidence_commitment'],
        ]);
        $this->assertDatabaseHas('audit_logs', [
            'event' => 'report_evidence.received',
        ]);
    }

    public function test_duplicate_evidence_is_idempotent(): void
    {
        $report = EncryptedReport::factory()->create();
        $this->authenticateAnonymouslyFor($report);
        $payload = $this->validEvidencePayload();

        $this->postEvidence($report, $payload)->assertCreated();
        $response = $this->postEvidence($report, $payload);

        $response->assertAccepted();
        $this->assertDatabaseCount('report_evidence', 1);
    }

    public function test_evidence_submission_rejects_an_invalid_commitment(): void
    {
        $report = EncryptedReport::factory()->create();
        $this->authenticateAnonymouslyFor($report);
        $payload = $this->validEvidencePayload();
        $payload['evidence_commitment'] = 'not-a-sha256-commitment';

        $response = $this->postEvidence($report, $payload);

        $response->assertUnprocessable()
            ->assertJsonValidationErrors(['evidence_commitment']);
    }

    public function test_evidence_submission_requires_an_anonymous_session(): void
    {
        $report = EncryptedReport::factory()->create();

        $response = $this->postJson('/api/v1/reports/'.$report->id.'/evidence', $this->validEvidencePayload());

        $response->assertUnauthorized();
    }

    public function test_evidence_from_another_school_session_returns_not_found(): void
    {
        $report = EncryptedReport::factory()->create();
        AnonymousSession::factory()->create([
            'token_hash' => hash('sha256', self::ANONYMOUS_TOKEN),
        ]);

        $response = $this->postEvidence($report, $this->validEvidencePayload());

        $response->assertNotFound();
        $this->assertDatabaseCount('report_evidence', 0);
    }

    /** @param array<string, mixed> $payload */
    private function postEvidence(EncryptedReport $report, array $payload): TestResponse
    {
        return $this->withToken(self::ANONYMOUS_TOKEN)
            ->postJson('/api/v1/reports/'.$report->id.'/evidence', $payload);
    }

    private function authenticateAnonymouslyFor(EncryptedReport $report): void
    {
        AnonymousSession::factory()->create([
            'school_id' => $report->school_id,
            'token_hash' => hash('sha256', self::ANONYMOUS_TOKEN),
        ]);
    }

    /** @return array<string, mixed> */
    private function validEvidencePayload(): array
    {
        return [
            'client_evidence_id' => (string) Str::uuid(),
            'media_type' => 'audio',
            'encrypted_metadata' => base64_encode('encrypted-metadata'),
            'ciphertext_reference' => 'evidence/'.(string) Str::uuid(),
            'evidence_commitment' => hash('sha256', 'original-evidence'),
            'size_bytes' => 2048,
            'chunk_count' => 1,
        ];
    }
}
