<?php

namespace Tests\Feature;

use App\Enums\ReportStatus;
use App\Models\School;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Str;
use Tests\TestCase;

class EncryptedReportSubmissionTest extends TestCase
{
    use RefreshDatabase;

    public function test_valid_encrypted_report_is_stored_without_opening_a_case_below_the_threshold(): void
    {
        $school = School::factory()->create(['testimony_threshold' => 3]);
        $payload = $this->validReportPayload($school, 'fingerprint-one', 1);

        $response = $this->postJson('/api/v1/reports', $payload);

        $response->assertCreated()
            ->assertJsonPath('data.client_report_id', $payload['client_report_id'])
            ->assertJsonPath('data.status', ReportStatus::Sealed->value);

        $this->assertDatabaseHas('encrypted_reports', [
            'school_id' => $school->id,
            'client_report_id' => $payload['client_report_id'],
            'status' => ReportStatus::Sealed->value,
        ]);
        $this->assertDatabaseCount('case_files', 0);
        $this->assertDatabaseHas('audit_logs', [
            'event' => 'encrypted_report.received',
        ]);
    }

    public function test_third_matching_report_opens_a_case_file_and_releases_matching_reports(): void
    {
        $school = School::factory()->create(['testimony_threshold' => 3]);
        $fingerprint = hash('sha256', 'same-target');

        $this->postJson('/api/v1/reports', $this->validReportPayload($school, $fingerprint, 1))->assertCreated();
        $this->postJson('/api/v1/reports', $this->validReportPayload($school, $fingerprint, 2))->assertCreated();
        $this->assertDatabaseCount('case_files', 0);

        $this->postJson('/api/v1/reports', $this->validReportPayload($school, $fingerprint, 3))->assertCreated();

        $this->assertDatabaseHas('case_files', [
            'school_id' => $school->id,
            'report_count' => 3,
            'status' => 'new',
        ]);
        $this->assertDatabaseCount('case_files', 1);
        $this->assertSame(
            3,
            \App\Models\EncryptedReport::query()->where('status', ReportStatus::Released->value)->count(),
        );
        $this->assertDatabaseHas('case_status_events', [
            'status' => 'new',
            'actor_label' => 'system',
        ]);
        $this->assertDatabaseHas('audit_logs', [
            'event' => 'case_file.opened',
        ]);
    }

    public function test_immediate_report_opens_a_case_without_waiting_for_the_threshold(): void
    {
        $school = School::factory()->create(['testimony_threshold' => 3]);
        $payload = $this->validReportPayload($school, 'fingerprint-immediate', 1, 'immediate');

        $response = $this->postJson('/api/v1/reports', $payload);

        $response->assertCreated()
            ->assertJsonPath('data.status', ReportStatus::Released->value);
        $this->assertDatabaseHas('case_files', [
            'school_id' => $school->id,
            'report_count' => 1,
            'urgency_level' => 'immediate',
        ]);
    }

    public function test_duplicate_client_report_is_idempotent(): void
    {
        $school = School::factory()->create();
        $payload = $this->validReportPayload($school, 'fingerprint-duplicate', 1);

        $this->postJson('/api/v1/reports', $payload)->assertCreated();
        $response = $this->postJson('/api/v1/reports', $payload);

        $response->assertAccepted()
            ->assertJsonPath('data.client_report_id', $payload['client_report_id']);
        $this->assertDatabaseCount('encrypted_reports', 1);
    }

    public function test_report_submission_rejects_an_empty_payload(): void
    {
        $response = $this->postJson('/api/v1/reports', []);

        $response->assertUnprocessable()
            ->assertJsonValidationErrors([
                'school_id',
                'client_report_id',
                'encrypted_payload',
                'wrapped_keys',
                'correlation_fingerprint',
                'content_commitment',
                'urgency_level',
                'client_created_at',
            ]);
    }

    /** @return array<string, mixed> */
    private function validReportPayload(
        School $school,
        string $fingerprint,
        int $sequence,
        string $urgency = 'standard',
    ): array {
        return [
            'school_id' => $school->id,
            'client_report_id' => (string) Str::uuid(),
            'encrypted_payload' => base64_encode('opaque-ciphertext-'.$sequence),
            'payload_nonce' => base64_encode('nonce-'.$sequence),
            'wrapped_keys' => [
                [
                    'recipient_key_id' => (string) Str::uuid(),
                    'wrapped_key' => base64_encode('wrapped-key-'.$sequence),
                    'algorithm' => 'x25519-xsalsa20-poly1305',
                ],
            ],
            'correlation_fingerprint' => strlen($fingerprint) === 64 ? $fingerprint : hash('sha256', $fingerprint),
            'content_commitment' => hash('sha256', 'content-'.$sequence.'-'.$fingerprint),
            'urgency_level' => $urgency,
            'client_created_at' => now()->toIso8601String(),
        ];
    }
}
