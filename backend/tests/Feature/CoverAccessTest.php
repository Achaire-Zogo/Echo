<?php

namespace Tests\Feature;

use App\Mail\CoverAccessResetCodeMail;
use App\Models\CoverAccessCredential;
use App\Models\School;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Mail;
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

    public function test_recovery_email_is_stored_encrypted_and_reset_code_can_change_the_access_code(): void
    {
        Mail::fake();
        $school = School::factory()->create();
        $payload = [
            'school_id' => $school->id,
            'installation_id' => '11111111-1111-4111-8111-111111111111',
            'access_code' => '5317',
        ];
        $this->postJson('/api/v1/cover-access/register', $payload)->assertCreated();

        $this->postJson('/api/v1/cover-access/recovery-email', [
            'school_id' => $school->id,
            'installation_id' => $payload['installation_id'],
            'access_code' => '5317',
            'recovery_email' => 'eleve@example.test',
        ])->assertOk()->assertJsonPath('data.recovery_email_configured', true);

        $rawEmail = DB::table('cover_access_credentials')->value('recovery_email');
        $this->assertIsString($rawEmail);
        $this->assertStringNotContainsString('eleve@example.test', $rawEmail);
        $this->assertSame('eleve@example.test', CoverAccessCredential::query()->sole()->recovery_email);

        $this->postJson('/api/v1/cover-access/recovery/request', [
            'school_id' => $school->id,
            'installation_id' => $payload['installation_id'],
        ])->assertAccepted()->assertJsonPath('data.accepted', true);

        $resetCode = null;
        Mail::assertSent(CoverAccessResetCodeMail::class, function (CoverAccessResetCodeMail $mail) use (&$resetCode): bool {
            $resetCode = $mail->resetCode;

            return $mail->hasTo('eleve@example.test');
        });
        $this->assertNotNull($resetCode);

        $this->postJson('/api/v1/cover-access/recovery/consume', [
            'school_id' => $school->id,
            'installation_id' => $payload['installation_id'],
            'reset_code' => $resetCode,
            'access_code' => '9426',
        ])->assertOk()->assertJsonPath('data.reset', true);

        $this->postJson('/api/v1/cover-access/verify', [...$payload, 'access_code' => '9426'])
            ->assertOk()
            ->assertJsonPath('data.verified', true);
        $this->postJson('/api/v1/cover-access/verify', $payload)
            ->assertOk()
            ->assertJsonPath('data.verified', false);
    }

    public function test_recovery_email_cannot_be_changed_without_the_current_access_code(): void
    {
        $school = School::factory()->create();
        $payload = [
            'school_id' => $school->id,
            'installation_id' => '11111111-1111-4111-8111-111111111111',
            'access_code' => '5317',
        ];
        $this->postJson('/api/v1/cover-access/register', $payload)->assertCreated();

        $this->postJson('/api/v1/cover-access/recovery-email', [
            'school_id' => $school->id,
            'installation_id' => $payload['installation_id'],
            'access_code' => '0000',
            'recovery_email' => 'attaquant@example.test',
        ])->assertNotFound();

        $this->assertNull(CoverAccessCredential::query()->sole()->recovery_email);
    }

    public function test_wrong_reset_code_is_refused_and_counted(): void
    {
        Mail::fake();
        $school = School::factory()->create();
        $installationId = '11111111-1111-4111-8111-111111111111';
        $this->postJson('/api/v1/cover-access/register', [
            'school_id' => $school->id,
            'installation_id' => $installationId,
            'access_code' => '5317',
        ])->assertCreated();
        $this->postJson('/api/v1/cover-access/recovery-email', [
            'school_id' => $school->id,
            'installation_id' => $installationId,
            'access_code' => '5317',
            'recovery_email' => 'eleve@example.test',
        ])->assertOk();
        $this->postJson('/api/v1/cover-access/recovery/request', [
            'school_id' => $school->id,
            'installation_id' => $installationId,
        ])->assertAccepted();

        $this->postJson('/api/v1/cover-access/recovery/consume', [
            'school_id' => $school->id,
            'installation_id' => $installationId,
            'reset_code' => '000000',
            'access_code' => '9426',
        ])->assertGone();

        $this->assertSame(1, CoverAccessCredential::query()->sole()->reset_attempts);
    }

    public function test_expired_reset_code_is_refused_without_changing_the_access_code(): void
    {
        Mail::fake();
        $school = School::factory()->create();
        $payload = [
            'school_id' => $school->id,
            'installation_id' => '11111111-1111-4111-8111-111111111111',
            'access_code' => '5317',
        ];
        $this->postJson('/api/v1/cover-access/register', $payload)->assertCreated();
        $this->postJson('/api/v1/cover-access/recovery-email', [
            ...$payload,
            'recovery_email' => 'eleve@example.test',
        ])->assertOk();
        $this->postJson('/api/v1/cover-access/recovery/request', [
            'school_id' => $school->id,
            'installation_id' => $payload['installation_id'],
        ])->assertAccepted();
        $resetCode = $this->sentResetCode('eleve@example.test');

        $this->travel(11)->minutes();

        $this->postJson('/api/v1/cover-access/recovery/consume', [
            'school_id' => $school->id,
            'installation_id' => $payload['installation_id'],
            'reset_code' => $resetCode,
            'access_code' => '9426',
        ])->assertGone();

        $this->postJson('/api/v1/cover-access/verify', $payload)
            ->assertOk()
            ->assertJsonPath('data.verified', true);
    }

    public function test_reset_request_without_recovery_email_is_accepted_without_sending_mail(): void
    {
        Mail::fake();
        $school = School::factory()->create();
        $payload = [
            'school_id' => $school->id,
            'installation_id' => '11111111-1111-4111-8111-111111111111',
        ];
        $this->postJson('/api/v1/cover-access/register', [
            ...$payload,
            'access_code' => '5317',
        ])->assertCreated();

        $this->postJson('/api/v1/cover-access/recovery/request', $payload)
            ->assertAccepted()
            ->assertJsonPath('data.accepted', true);

        Mail::assertNothingSent();
    }

    public function test_validates_the_cover_access_payload(): void
    {
        $this->postJson('/api/v1/cover-access/register', [])
            ->assertUnprocessable()
            ->assertJsonValidationErrors(['school_id', 'installation_id', 'access_code']);
    }

    private function sentResetCode(string $email): string
    {
        $resetCode = null;
        Mail::assertSent(CoverAccessResetCodeMail::class, function (CoverAccessResetCodeMail $mail) use (&$resetCode, $email): bool {
            $resetCode = $mail->resetCode;

            return $mail->hasTo($email);
        });
        $this->assertNotNull($resetCode);

        return $resetCode;
    }
}
