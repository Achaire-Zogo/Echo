<?php

namespace Tests\Feature;

use App\Enums\CaseStatus;
use App\Enums\ReportStatus;
use App\Models\CaseFile;
use App\Models\EncryptedReport;
use App\Models\ReferentAccessToken;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class ReferentDashboardTest extends TestCase
{
    use RefreshDatabase;

    private const REFERENT_TOKEN = 'dashboard-test-token-with-enough-entropy';

    protected function setUp(): void
    {
        parent::setUp();

        $this->withoutVite();
    }

    public function test_dashboard_redirects_guests_to_the_referent_login(): void
    {
        $response = $this->get('/dashboard');

        $response->assertRedirect(route('dashboard.login'));
    }

    public function test_referent_can_login_and_see_only_school_dashboard_data(): void
    {
        $accessToken = $this->createAccessToken();
        $ownCaseFile = CaseFile::factory()->for($accessToken->referent->school)->create();
        $foreignCaseFile = CaseFile::factory()->create();

        $loginResponse = $this->post(route('dashboard.login.store'), [
            'token' => self::REFERENT_TOKEN,
        ]);

        $loginResponse->assertRedirect(route('dashboard.index'));
        $this->assertAuthenticatedSessionFor($accessToken);

        $response = $this->get(route('dashboard.index'));

        $response->assertOk()
            ->assertSeeText('Tableau de vigilance')
            ->assertSeeText($accessToken->referent->school->name)
            ->assertSeeText('Dossiers à traiter');
        $response->assertSee('Dossier '.strtoupper(substr($ownCaseFile->id, -8)), false)
            ->assertDontSee('Dossier '.strtoupper(substr($foreignCaseFile->id, -8)), false);
    }

    public function test_login_rejects_an_invalid_token_with_a_generic_error(): void
    {
        $response = $this->from(route('dashboard.login'))->post(route('dashboard.login.store'), [
            'token' => str_repeat('x', 64),
        ]);

        $response->assertRedirect(route('dashboard.login'))
            ->assertSessionHasErrors(['token' => 'Jeton référent invalide, expiré ou révoqué.']);
        $this->assertFalse(session()->has('declic_dashboard_referent_id'));
    }

    public function test_revoked_token_cannot_open_a_dashboard_session(): void
    {
        $this->createAccessToken(['revoked_at' => now()]);

        $response = $this->post(route('dashboard.login.store'), [
            'token' => self::REFERENT_TOKEN,
        ]);

        $response->assertSessionHasErrors('token');
        $this->assertFalse(session()->has('declic_dashboard_referent_id'));
    }

    public function test_case_detail_is_available_and_viewing_it_is_audited(): void
    {
        $accessToken = $this->createAccessToken();
        $caseFile = CaseFile::factory()
            ->for($accessToken->referent->school)
            ->create();
        $this->login();

        $response = $this->get(route('dashboard.cases.show', $caseFile));

        $response->assertOk()
            ->assertSeeText('Signalements associés')
            ->assertSeeText('Trajectoire du dossier');
        $this->assertDatabaseHas('audit_logs', [
            'event' => 'case_file.viewed',
            'auditable_id' => $caseFile->id,
        ]);
    }

    public function test_case_detail_from_another_school_returns_not_found(): void
    {
        $this->createAccessToken();
        $foreignCaseFile = CaseFile::factory()->create();
        $this->login();

        $response = $this->get(route('dashboard.cases.show', $foreignCaseFile));

        $response->assertNotFound();
    }

    public function test_case_detail_ships_envelopes_for_browser_decryption_without_ever_rendering_plaintext(): void
    {
        $accessToken = $this->createAccessToken();
        $caseFile = CaseFile::factory()
            ->for($accessToken->referent->school)
            ->create();
        EncryptedReport::factory()
            ->for($accessToken->referent->school)
            ->create([
                'correlation_fingerprint' => $caseFile->correlation_fingerprint,
                'encrypted_payload' => base64_encode(json_encode([
                    'v' => 1,
                    'scheme' => 'declic-hybrid-envelope-v1',
                    'sentinel' => 'SECRET-NARRATIVE-MUST-NOT-RENDER',
                ])),
                'status' => ReportStatus::Released,
            ]);
        $this->login();

        $response = $this->get(route('dashboard.cases.show', $caseFile));

        $response->assertOk()
            ->assertSee('declic-decrypt-form', false)
            ->assertSee('declic-decryptor.js')
            ->assertDontSee('SECRET-NARRATIVE-MUST-NOT-RENDER');
    }

    public function test_case_detail_lists_evidence_metadata(): void
    {
        $accessToken = $this->createAccessToken();
        $caseFile = CaseFile::factory()
            ->for($accessToken->referent->school)
            ->create();
        $report = EncryptedReport::factory()
            ->for($accessToken->referent->school)
            ->create([
                'correlation_fingerprint' => $caseFile->correlation_fingerprint,
                'status' => ReportStatus::Released,
            ]);
        $report->evidence()->create([
            'client_evidence_id' => 'evidence-1',
            'media_type' => 'audio',
            'ciphertext_reference' => 'local-only',
            'evidence_commitment' => str_repeat('ab', 32),
            'size_bytes' => 20480,
            'chunk_count' => 1,
        ]);
        $this->login();

        $response = $this->get(route('dashboard.cases.show', $caseFile));

        $response->assertOk()
            ->assertSee('Audio')
            ->assertSee('20,0 Ko')
            ->assertDontSee('abababababab');
    }

    public function test_referent_can_update_case_status_from_the_dashboard(): void
    {
        $accessToken = $this->createAccessToken();
        $caseFile = CaseFile::factory()
            ->for($accessToken->referent->school)
            ->create(['status' => CaseStatus::New]);
        $this->login();

        $response = $this->post(route('dashboard.cases.status.update', $caseFile), [
            'status' => CaseStatus::Reviewing->value,
        ]);

        $response->assertRedirect(route('dashboard.cases.show', $caseFile));
        $this->assertSame(CaseStatus::Reviewing, $caseFile->refresh()->status);
        $this->assertDatabaseHas('case_status_events', [
            'case_file_id' => $caseFile->id,
            'status' => CaseStatus::Reviewing->value,
            'actor_label' => 'referent-dashboard',
        ]);
        $this->assertDatabaseHas('audit_logs', [
            'event' => 'case_status.changed',
            'auditable_id' => $caseFile->id,
        ]);
    }

    public function test_status_update_rejects_an_unknown_status(): void
    {
        $accessToken = $this->createAccessToken();
        $caseFile = CaseFile::factory()
            ->for($accessToken->referent->school)
            ->create();
        $this->login();

        $response = $this->from(route('dashboard.cases.show', $caseFile))
            ->post(route('dashboard.cases.status.update', $caseFile), [
                'status' => 'not-a-status',
            ]);

        $response->assertRedirect(route('dashboard.cases.show', $caseFile))
            ->assertSessionHasErrors('status');
        $this->assertSame(CaseStatus::New, $caseFile->refresh()->status);
    }

    public function test_status_update_for_another_school_returns_not_found(): void
    {
        $this->createAccessToken();
        $foreignCaseFile = CaseFile::factory()->create();
        $this->login();

        $response = $this->post(route('dashboard.cases.status.update', $foreignCaseFile), [
            'status' => CaseStatus::Reviewing->value,
        ]);

        $response->assertNotFound();
        $this->assertSame(CaseStatus::New, $foreignCaseFile->refresh()->status);
    }

    public function test_dashboard_escapes_dangerous_school_names(): void
    {
        $accessToken = $this->createAccessToken();
        $accessToken->referent->school->forceFill([
            'name' => 'Lycée <script>alert(1)</script>',
        ])->save();
        $this->login();

        $response = $this->get(route('dashboard.index'));

        $response->assertOk()
            ->assertSee('Lycée &lt;script&gt;alert(1)&lt;/script&gt;', false)
            ->assertDontSee('<script>alert(1)</script>', false);
    }

    public function test_referent_can_logout(): void
    {
        $this->createAccessToken();
        $this->login();

        $response = $this->post(route('dashboard.logout'));

        $response->assertRedirect(route('dashboard.login'));
        $this->assertFalse(session()->has('declic_dashboard_referent_id'));
    }

    private function login(): void
    {
        $this->post(route('dashboard.login.store'), [
            'token' => self::REFERENT_TOKEN,
        ])->assertRedirect(route('dashboard.index'));
    }

    private function createAccessToken(array $attributes = []): ReferentAccessToken
    {
        return ReferentAccessToken::factory()->create([
            'token_hash' => hash('sha256', self::REFERENT_TOKEN),
            ...$attributes,
        ]);
    }

    private function assertAuthenticatedSessionFor(ReferentAccessToken $accessToken): void
    {
        $this->assertSame($accessToken->referent_id, session('declic_dashboard_referent_id'));
        $this->assertSame(hash('sha256', self::REFERENT_TOKEN), session('declic_dashboard_token_hash'));
        $this->assertNotSame(self::REFERENT_TOKEN, session('declic_dashboard_token_hash'));
    }
}
