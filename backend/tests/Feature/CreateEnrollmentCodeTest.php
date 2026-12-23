<?php

namespace Tests\Feature;

use App\Models\School;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Artisan;
use Tests\TestCase;

class CreateEnrollmentCodeTest extends TestCase
{
    use RefreshDatabase;

    public function test_command_creates_only_the_hash_of_an_enrollment_code(): void
    {
        $school = School::factory()->create(['code' => 'LYC-TEST']);

        $exitCode = Artisan::call('declic:create-enrollment-code', ['school' => 'LYC-TEST']);
        $output = Artisan::output();
        $outputLines = array_values(array_filter(array_map('trim', explode("\n", $output))));
        $plainCode = end($outputLines);

        $this->assertSame(0, $exitCode);
        $this->assertStringContainsString('school_id: '.$school->id, $output);
        $this->assertMatchesRegularExpression('/^DECLIC-([A-F0-9]{4}-){4}[A-F0-9]{4}$/', $plainCode);

        $enrollmentCode = $school->enrollmentCodes()->sole();

        $this->assertSame(hash('sha256', $plainCode), $enrollmentCode->code_hash);
        $this->assertNotSame($plainCode, $enrollmentCode->code_hash);
    }

    public function test_command_fails_when_the_school_does_not_exist(): void
    {
        $this->artisan('declic:create-enrollment-code', ['school' => 'UNKNOWN'])
            ->expectsOutputToContain('Établissement introuvable')
            ->assertFailed();
    }
}
