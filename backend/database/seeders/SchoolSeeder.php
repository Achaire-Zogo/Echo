<?php

namespace Database\Seeders;

use App\Enums\ReferentType;
use App\Models\Referent;
use App\Models\School;
use Illuminate\Database\Seeder;

class SchoolSeeder extends Seeder
{
    public function run(): void
    {
        $school = School::firstOrCreate(
            ['code' => 'LYC-PILOTE'],
            [
                'name' => 'Lycée pilote Écho',
                'testimony_threshold' => 3,
            ],
        );

        $referent = Referent::firstOrCreate(
            [
                'school_id' => $school->id,
                'type' => ReferentType::SchoolReferent->value,
            ],
            [
                'display_name' => 'Référent scolaire pilote',
                'is_active' => true,
            ],
        );

        $referent->keys()->firstOrCreate(
            ['key_version' => 1],
            [
                'algorithm' => 'X25519',
                'public_key' => base64_encode(random_bytes(32)),
                'valid_from' => now()->subDay(),
                'valid_until' => now()->addYear(),
            ],
        );
    }
}
