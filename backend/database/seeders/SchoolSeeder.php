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
                'name' => 'Lycée pilote Déclic',
                'testimony_threshold' => 3,
            ],
        );

        $referent = Referent::firstOrCreate(
            [
                'school_id' => $school->id,
                'type' => ReferentType::SchoolReferent->value,
            ],
            [
                'display_name' => 'Conseiller d’orientation pilote',
                'is_active' => true,
            ],
        );

        // Clé publique de démonstration FIXE : la privée correspondante est
        // documentée pour les démos. JAMAIS de clé fixe en production —
        // utiliser `php artisan declic:create-referent-key` à la place.
        $referent->keys()->firstOrCreate(
            ['key_version' => 1],
            [
                'algorithm' => 'X25519',
                'public_key' => env(
                    'DECLIC_REFERENT_DEMO_PUBLIC_KEY',
                    'G7UxWHzVh5v+4v5lX1hxlS9b0hf4IDkONlMb/VxT6Ek='
                ),
                'valid_from' => now()->subDay(),
                'valid_until' => now()->addYear(),
            ],
        );

        $demoEnrollmentCode = env('DECLIC_ENROLLMENT_DEMO_CODE');

        if (is_string($demoEnrollmentCode) && strlen($demoEnrollmentCode) >= 12) {
            $school->enrollmentCodes()->firstOrCreate(
                ['label' => 'Code de démonstration local'],
                [
                    'code_hash' => hash('sha256', $demoEnrollmentCode),
                    'max_uses' => 20,
                    'use_count' => 0,
                    'expires_at' => now()->addDays(30),
                ],
            );
        }

        $demoToken = env('DECLIC_REFERENT_DEMO_TOKEN');

        if (is_string($demoToken) && strlen($demoToken) >= 32) {
            $referent->accessTokens()->firstOrCreate(
                ['name' => 'Jeton de démonstration local'],
                [
                    'token_hash' => hash('sha256', $demoToken),
                    'expires_at' => now()->addDays(30),
                ],
            );
        }
    }
}
