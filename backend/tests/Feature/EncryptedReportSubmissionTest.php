<?php

namespace Tests\Feature;

use App\Enums\ReportStatus;
use App\Models\AnonymousSession;
use App\Models\AuditLog;
use App\Models\EncryptedReport;
use App\Models\School;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Str;
use Illuminate\Testing\TestResponse;
use Tests\TestCase;

class EncryptedReportSubmissionTest extends TestCase
{
    use RefreshDatabase;

    private const ANONYMOUS_TOKEN = 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';

    public function test_valid_encrypted_report_is_stored_without_opening_a_case_below_the_threshold(): void
    {
        $school = School::factory()->create(['testimony_threshold' => 3]);
        $this->authenticateAnonymouslyFor($school);
        $payload = $this->validReportPayload($school, 'fingerprint-one', 1);

        $response = $this->postReport($payload);

        $response->assertCreated()
            ->assertJsonPath('data.client_report_id', $payload['client_report_id'])
            ->assertJsonPath('data.status', ReportStatus::Sealed->value)
            ->assertJsonMissingPath('data.encrypted_payload')
            ->assertJsonMissingPath('data.wrapped_keys');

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
        $this->authenticateAnonymouslyFor($school);
        $fingerprint = hash('sha256', 'same-target');

        $secondToken = str_repeat('b', 64);
        $thirdToken = str_repeat('c', 64);
        $this->authenticateAnonymouslyFor($school, $secondToken);
        $this->authenticateAnonymouslyFor($school, $thirdToken);

        $this->postReport($this->validReportPayload($school, $fingerprint, 1))->assertCreated();
        $this->postReport($this->validReportPayload($school, $fingerprint, 2), $secondToken)->assertCreated();
        $this->assertDatabaseCount('case_files', 0);

        $this->postReport($this->validReportPayload($school, $fingerprint, 3), $thirdToken)->assertCreated();

        $this->assertDatabaseHas('case_files', [
            'school_id' => $school->id,
            'voice_count' => 3,
            'status' => 'new',
        ]);
        $this->assertDatabaseCount('case_files', 1);
        $this->assertSame(
            3,
            EncryptedReport::query()->where('status', ReportStatus::Released->value)->count(),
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
        $this->authenticateAnonymouslyFor($school);
        $payload = $this->validReportPayload($school, 'fingerprint-immediate', 1, 'immediate');

        $response = $this->postReport($payload);

        $response->assertCreated()
            ->assertJsonPath('data.status', ReportStatus::Released->value);
        $this->assertDatabaseHas('case_files', [
            'school_id' => $school->id,
            'voice_count' => 1,
            'urgency_level' => 'immediate',
        ]);
    }

    public function test_duplicate_client_report_is_idempotent(): void
    {
        $school = School::factory()->create();
        $this->authenticateAnonymouslyFor($school);
        $payload = $this->validReportPayload($school, 'fingerprint-duplicate', 1);

        $this->postReport($payload)->assertCreated();
        $response = $this->postReport($payload);

        $response->assertAccepted()
            ->assertJsonPath('data.client_report_id', $payload['client_report_id']);
        $this->assertDatabaseCount('encrypted_reports', 1);
    }

    public function test_report_submission_rejects_an_empty_payload(): void
    {
        $this->authenticateAnonymouslyFor(School::factory()->create());

        $response = $this->withToken(self::ANONYMOUS_TOKEN)->postJson('/api/v1/reports', []);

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

    public function test_audit_entries_are_chained_in_sequence(): void
    {
        $school = School::factory()->create();
        $this->authenticateAnonymouslyFor($school);

        $this->postReport($this->validReportPayload($school, 'chain-one', 1))->assertCreated();
        $this->postReport($this->validReportPayload($school, 'chain-two', 2))->assertCreated();

        $entries = AuditLog::query()->orderBy('sequence')->get();

        $this->assertSame(2, $entries->count());
        $this->assertSame(str_repeat('0', 64), $entries[0]->previous_hash);
        $this->assertSame($entries[0]->entry_hash, $entries[1]->previous_hash);
        $this->assertSame(
            hash('sha256', $entries[1]->previous_hash.'|'.$entries[1]->canonical_payload),
            $entries[1]->entry_hash,
        );
    }

    public function test_uppercase_fingerprints_are_normalized_before_correlation(): void
    {
        $school = School::factory()->create(['testimony_threshold' => 2]);
        $this->authenticateAnonymouslyFor($school);
        $fingerprint = strtoupper(hash('sha256', 'same-normalized-target'));

        $secondToken = str_repeat('b', 64);
        $this->authenticateAnonymouslyFor($school, $secondToken);

        $this->postReport($this->validReportPayload($school, $fingerprint, 1))->assertCreated();
        $this->postReport($this->validReportPayload($school, strtolower($fingerprint), 2), $secondToken)->assertCreated();

        $this->assertDatabaseCount('case_files', 1);
        $this->assertDatabaseHas('encrypted_reports', [
            'correlation_fingerprint' => strtolower($fingerprint),
        ]);
    }

    public function test_reports_from_the_same_anonymous_session_do_not_reach_the_threshold(): void
    {
        $school = School::factory()->create(['testimony_threshold' => 3]);
        $this->authenticateAnonymouslyFor($school);
        $fingerprint = hash('sha256', 'same-target-single-session');

        $this->postReport($this->validReportPayload($school, $fingerprint, 1))->assertCreated();
        $this->postReport($this->validReportPayload($school, $fingerprint, 2))->assertCreated();
        $this->postReport($this->validReportPayload($school, $fingerprint, 3))->assertCreated();

        $this->assertDatabaseCount('encrypted_reports', 3);
        $this->assertDatabaseCount('case_files', 0);
    }

    public function test_report_submission_requires_an_anonymous_session(): void
    {
        $school = School::factory()->create();

        $response = $this->postJson('/api/v1/reports', $this->validReportPayload($school, 'unauthenticated', 1));

        $response->assertUnauthorized();
        $this->assertDatabaseCount('encrypted_reports', 0);
    }

    private function postReport(array $payload, string $token = self::ANONYMOUS_TOKEN): TestResponse
    {
        return $this->withToken($token)->postJson('/api/v1/reports', $payload);
    }

    private function authenticateAnonymouslyFor(School $school, string $token = self::ANONYMOUS_TOKEN): void
    {
        AnonymousSession::factory()->create([
            'school_id' => $school->id,
            'token_hash' => hash('sha256', $token),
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
