<?php

namespace App\Console\Commands;

use App\Models\School;
use Illuminate\Console\Attributes\Description;
use Illuminate\Console\Attributes\Signature;
use Illuminate\Console\Command;

#[Signature('declic:create-enrollment-code {school : Identifiant ou code de l’établissement} {--uses=1} {--expires-in-days=30} {--label=}')]
#[Description('Crée un code d’inscription anonyme et ne conserve que son empreinte')]
class CreateEnrollmentCode extends Command
{
    public function handle(): int
    {
        $schoolIdentifier = (string) $this->argument('school');
        $school = School::query()
            ->where('id', $schoolIdentifier)
            ->orWhere('code', $schoolIdentifier)
            ->first();

        if ($school === null) {
            $this->error('Établissement introuvable.');

            return self::FAILURE;
        }

        $alphabeticalHex = strtoupper(bin2hex(random_bytes(10)));
        $plainCode = 'DECLIC-'.implode('-', str_split($alphabeticalHex, 4));
        $expiresInDays = (int) $this->option('expires-in-days');

        $school->enrollmentCodes()->create([
            'code_hash' => hash('sha256', $plainCode),
            'label' => $this->option('label') ?: null,
            'max_uses' => max(1, (int) $this->option('uses')),
            'use_count' => 0,
            'expires_at' => $expiresInDays > 0 ? now()->addDays($expiresInDays) : null,
        ]);

        $this->info('Code créé. Copiez-le maintenant : il ne sera plus affiché.');
        $this->line('school_id: '.$school->getKey());
        $this->line($plainCode);

        return self::SUCCESS;
    }
}
