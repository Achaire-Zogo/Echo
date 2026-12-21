<?php

namespace Tests\Feature;

use App\Models\EncryptedReport;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Str;
use Tests\TestCase;

class ReportEvidenceSubmissionTest extends TestCase
{
    use RefreshDatabase;

    public function test_valid_encrypted_evidence_is_attached_to_a_report(): void
    {
        $report = EncryptedReport::factory()->create();
        $payload = $this->validEvidencePayload();

        $response = $this->postJson('/api/v1/reports/'.$report->id.'/evidence', $payload);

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
        $payload = $this->validEvidencePayload();

        $this->postJson('/api/v1/reports/'.$report->id.'/evidence', $payload)->assertCreated();
        $response = $this->postJson('/api/v1/reports/'.$report->id.'/evidence', $payload);

        $response->assertAccepted();
        $this->assertDatabaseCount('report_evidence', 1);
    }

    public function test_evidence_submission_rejects_an_invalid_commitment(): void
    {
        $report = EncryptedReport::factory()->create();
        $payload = $this->validEvidencePayload();
        $payload['evidence_commitment'] = 'not-a-sha256-commitment';

        $response = $this->postJson('/api/v1/reports/'.$report->id.'/evidence', $payload);

        $response->assertUnprocessable()
            ->assertJsonValidationErrors(['evidence_commitment']);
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
