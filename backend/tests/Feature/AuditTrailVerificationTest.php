<?php

namespace Tests\Feature;

use App\Models\AuditLog;
use App\Services\AuditTrailService;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class AuditTrailVerificationTest extends TestCase
{
    use RefreshDatabase;

    public function test_audit_chain_verification_accepts_an_unmodified_sequence(): void
    {
        $service = app(AuditTrailService::class);
        $service->record('first.event');
        $service->record('second.event');

        $this->assertTrue($service->verifyChain());
    }

    public function test_audit_chain_verification_detects_a_modified_entry(): void
    {
        $service = app(AuditTrailService::class);
        $service->record('first.event');
        $service->record('second.event');

        AuditLog::query()->orderBy('sequence')->firstOrFail()->forceFill([
            'canonical_payload' => '{"tampered":true}',
        ])->save();

        $this->assertFalse($service->verifyChain());
    }
}
