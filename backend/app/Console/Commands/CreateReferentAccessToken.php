<?php

namespace App\Console\Commands;

use App\Models\Referent;
use App\Models\School;
use Illuminate\Console\Attributes\Description;
use Illuminate\Console\Attributes\Signature;
use Illuminate\Console\Command;

#[Signature('declic:create-referent-token {referent : Identifiant du référent ou code d’établissement} {--name=Console de démonstration} {--expires-in-days=30}')]
#[Description('Crée un jeton opaque de démonstration pour un référent et ne conserve que son empreinte')]
class CreateReferentAccessToken extends Command
{
    public function handle(): int
    {
        $identifier = (string) $this->argument('referent');
        $referent = Referent::find($identifier);

        if ($referent === null) {
            $school = School::where('code', $identifier)->first();
            $activeReferents = $school?->referents()->where('is_active', true)->get() ?? collect();

            if ($activeReferents->count() > 1) {
                $this->error('Plusieurs référents actifs existent pour cet établissement : utilisez l’identifiant du référent.');

                return self::FAILURE;
            }

            $referent = $activeReferents->first();
        }

        if ($referent === null) {
            $this->error('Référent introuvable.');

            return self::FAILURE;
        }

        $token = bin2hex(random_bytes(32));
        $expiresInDays = (int) $this->option('expires-in-days');

        $referent->accessTokens()->create([
            'name' => $this->option('name'),
            'token_hash' => hash('sha256', $token),
            'expires_at' => $expiresInDays > 0 ? now()->addDays($expiresInDays) : null,
        ]);

        $this->info('Jeton créé. Copiez-le maintenant : il ne sera plus affiché.');
        $this->line($token);

        return self::SUCCESS;
    }
}
