<?php

namespace Tests\Feature;

use App\Models\EnrollmentCode;
use App\Models\School;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Str;
use Tests\TestCase;

class EnrollmentExchangeTest extends TestCase
{
    use RefreshDatabase;

    private const ENROLLMENT_CODE = 'DECLIC-TEST-VALID-CODE';

    public function test_valid_enrollment_code_issues_an_opaque_anonymous_token(): void
    {
        $school = School::factory()->create();
        EnrollmentCode::factory()->create([
            'school_id' => $school->id,
            'code_hash' => hash('sha256', self::ENROLLMENT_CODE),
        ]);

        $response = $this->postJson('/api/v1/enrollment/exchange', [
            'school_id' => $school->id,
            'enrollment_code' => self::ENROLLMENT_CODE,
        ]);

        $response->assertCreated()
            ->assertJsonStructure(['anonymous_token', 'expires_at']);

        $plainToken = $response->json('anonymous_token');

        $this->assertSame(64, strlen($plainToken));
        $this->assertDatabaseHas('anonymous_sessions', [
            'school_id' => $school->id,
            'token_hash' => hash('sha256', $plainToken),
        ]);
        $this->assertDatabaseHas('enrollment_codes', [
            'school_id' => $school->id,
            'use_count' => 1,
        ]);
    }

    public function test_enrollment_code_cannot_be_used_beyond_its_limit(): void
    {
        $school = School::factory()->create();
        EnrollmentCode::factory()->create([
            'school_id' => $school->id,
            'code_hash' => hash('sha256', self::ENROLLMENT_CODE),
            'max_uses' => 1,
        ]);
        $payload = [
            'school_id' => $school->id,
            'enrollment_code' => self::ENROLLMENT_CODE,
        ];

        $this->postJson('/api/v1/enrollment/exchange', $payload)->assertCreated();
        $response = $this->postJson('/api/v1/enrollment/exchange', $payload);

        $response->assertGone()
            ->assertJsonPath('message', 'Code d’inscription invalide ou expiré.');
    }

    public function test_invalid_enrollment_code_uses_the_same_refusal_response(): void
    {
        $school = School::factory()->create();

        $response = $this->postJson('/api/v1/enrollment/exchange', [
            'school_id' => $school->id,
            'enrollment_code' => 'DECLIC-INVALID-CODE',
        ]);

        $response->assertGone()
            ->assertJsonPath('message', 'Code d’inscription invalide ou expiré.');
    }

    public function test_issued_anonymous_token_can_submit_an_encrypted_report(): void
    {
        $school = School::factory()->create();
        EnrollmentCode::factory()->create([
            'school_id' => $school->id,
            'code_hash' => hash('sha256', self::ENROLLMENT_CODE),
        ]);

        $exchangeResponse = $this->postJson('/api/v1/enrollment/exchange', [
            'school_id' => $school->id,
            'enrollment_code' => self::ENROLLMENT_CODE,
        ]);
        $token = $exchangeResponse->json('anonymous_token');

        $response = $this->withToken($token)->postJson('/api/v1/reports', [
            'school_id' => $school->id,
            'client_report_id' => (string) Str::uuid(),
            'encrypted_payload' => base64_encode('opaque-ciphertext'),
            'payload_nonce' => base64_encode('nonce'),
            'wrapped_keys' => [
                [
                    'recipient_key_id' => (string) Str::uuid(),
                    'wrapped_key' => base64_encode('wrapped-key'),
                    'algorithm' => 'x25519-xsalsa20-poly1305',
                ],
            ],
            'correlation_fingerprint' => hash('sha256', 'target'),
            'content_commitment' => hash('sha256', 'content'),
            'urgency_level' => 'standard',
            'client_created_at' => now()->toIso8601String(),
        ]);

        $response->assertCreated();
    }

    public function test_anonymous_token_from_another_school_cannot_submit_a_report(): void
    {
        $school = School::factory()->create();
        $otherSchool = School::factory()->create();
        EnrollmentCode::factory()->create([
            'school_id' => $otherSchool->id,
            'code_hash' => hash('sha256', self::ENROLLMENT_CODE),
        ]);

        $exchangeResponse = $this->postJson('/api/v1/enrollment/exchange', [
            'school_id' => $otherSchool->id,
            'enrollment_code' => self::ENROLLMENT_CODE,
        ]);

        $response = $this->withToken($exchangeResponse->json('anonymous_token'))
            ->postJson('/api/v1/reports', [
                'school_id' => $school->id,
                'client_report_id' => (string) Str::uuid(),
                'encrypted_payload' => base64_encode('opaque-ciphertext'),
                'payload_nonce' => base64_encode('nonce'),
                'wrapped_keys' => [],
                'correlation_fingerprint' => hash('sha256', 'target'),
                'content_commitment' => hash('sha256', 'content'),
                'urgency_level' => 'standard',
                'client_created_at' => now()->toIso8601String(),
            ]);

        $response->assertForbidden();
        $this->assertDatabaseCount('encrypted_reports', 0);
    }
}
