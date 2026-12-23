<?php

namespace App\Console\Commands;

use App\Models\Referent;
use App\Models\School;
use Illuminate\Console\Attributes\Description;
use Illuminate\Console\Attributes\Signature;
use Illuminate\Console\Command;

#[Signature('declic:create-referent-key {referent : Identifiant du référent ou code d’établissement} {--revoke-others : Révoque les autres clés du référent}')]
#[Description('Génère une vraie paire de clés X25519 pour un référent : la clé publique est enregistrée, la clé privée affichée une seule fois')]
class CreateReferentKey extends Command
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

        $keyPair = sodium_crypto_box_keypair();
        $secretKeyBase64 = base64_encode(sodium_crypto_box_secretkey($keyPair));
        $publicKeyBase64 = base64_encode(sodium_crypto_box_publickey($keyPair));

        $keyVersion = ((int) $referent->keys()->max('key_version')) + 1;

        if ($this->option('revoke-others')) {
            $referent->keys()->whereNull('revoked_at')->update(['revoked_at' => now()]);
        }

        $key = $referent->keys()->create([
            'algorithm' => 'X25519',
            'public_key' => $publicKeyBase64,
            'key_version' => $keyVersion,
            'valid_from' => now(),
        ]);

        $this->info('Clé publique enregistrée (version '.$keyVersion.').');
        $this->line('recipient_key_id: '.$key->id);
        $this->warn('Clé privée du référent — copiez-la maintenant, elle ne sera plus affichée et n’est pas conservée par le serveur :');
        $this->line($secretKeyBase64);

        sodium_memzero($secretKeyBase64);
        sodium_memzero($keyPair);

        return self::SUCCESS;
    }
}
