<?php

namespace Tests\Feature;

use App\Models\School;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class SchoolDirectoryTest extends TestCase
{
    use RefreshDatabase;

    public function test_it_lists_school_identifiers_without_sensitive_data(): void
    {
        $school = School::factory()->create([
            'name' => 'Lycée Pilote',
            'code' => 'LYC-PILOTE',
        ]);

        $response = $this->getJson('/api/v1/schools');

        $response->assertOk();
        $response->assertJsonFragment([
            'id' => $school->id,
            'code' => 'LYC-PILOTE',
            'name' => 'Lycée Pilote',
        ]);
        $response->assertJsonMissing(['testimony_threshold' => $school->testimony_threshold]);
    }
}
