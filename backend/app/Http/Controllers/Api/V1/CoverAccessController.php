<?php

namespace App\Http\Controllers\Api\V1;

use App\Mail\CoverAccessResetCodeMail;
use App\Models\CoverAccessCredential;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Mail;

class CoverAccessController
{
    public function register(Request $request): JsonResponse
    {
        $validated = $this->validatePayload($request);

        CoverAccessCredential::query()->updateOrCreate(
            [
                'school_id' => $validated['school_id'],
                'installation_id' => $validated['installation_id'],
            ],
            ['code_hash' => $this->hashCode($validated)]
        );

        return response()->json([
            'data' => ['registered' => true],
        ], 201);
    }

    public function verify(Request $request): JsonResponse
    {
        $validated = $this->validatePayload($request);

        $verified = CoverAccessCredential::query()
            ->where('school_id', $validated['school_id'])
            ->where('installation_id', $validated['installation_id'])
            ->where('code_hash', $this->hashCode($validated))
            ->exists();

        return response()->json([
            'data' => ['verified' => $verified],
        ]);
    }

    public function updateRecoveryEmail(Request $request): JsonResponse
    {
        $validated = $this->validatePayload($request, [
            'recovery_email' => ['nullable', 'email', 'max:255'],
        ]);

        $credential = $this->credentialFor($validated);
        $codeMatches = $credential !== null
            && hash_equals($credential->code_hash, $this->hashCode($validated));
        if (! $codeMatches) {
            return response()->json([
                'message' => 'Code ou installation non reconnu.',
            ], 404);
        }

        $credential->forceFill([
            'recovery_email' => $validated['recovery_email'] ?? null,
            'recovery_email_set_at' => ($validated['recovery_email'] ?? null) !== null ? now() : null,
        ])->save();

        return response()->json([
            'data' => ['recovery_email_configured' => $credential->recovery_email !== null],
        ]);
    }

    public function requestResetCode(Request $request): JsonResponse
    {
        $validated = $this->validateInstallationPayload($request);
        $credential = $this->credentialFor($validated);

        if ($credential?->recovery_email !== null) {
            $resetCode = str_pad((string) random_int(0, 999999), 6, '0', STR_PAD_LEFT);
            $credential->forceFill([
                'reset_code_hash' => $this->hashResetCode($validated, $resetCode),
                'reset_code_expires_at' => now()->addMinutes(10),
                'reset_attempts' => 0,
            ])->save();

            Mail::to($credential->recovery_email)->send(
                new CoverAccessResetCodeMail($resetCode)
            );
        }

        return response()->json([
            'data' => ['accepted' => true],
        ], 202);
    }

    public function consumeResetCode(Request $request): JsonResponse
    {
        $validated = $this->validatePayload($request, [
            'reset_code' => ['required', 'string', 'digits:6'],
        ]);
        $credential = $this->credentialFor($validated);
        $resetHash = $this->hashResetCode($validated, $validated['reset_code']);
        $usable = $credential !== null
            && $credential->reset_code_hash !== null
            && $credential->reset_code_expires_at?->isFuture()
            && $credential->reset_attempts < 5;

        $storedResetHash = $credential?->reset_code_hash;
        $matchesStoredResetCode = is_string($storedResetHash)
            && hash_equals($storedResetHash, $resetHash);

        if (! $usable || ! $matchesStoredResetCode) {
            if ($credential !== null && $credential->reset_code_hash !== null) {
                $credential->forceFill([
                    'reset_attempts' => $credential->reset_attempts + 1,
                ])->save();
            }

            return response()->json([
                'message' => 'Code de réinitialisation invalide ou expiré.',
            ], 410);
        }

        $credential->forceFill([
            'code_hash' => $this->hashCode($validated),
            'reset_code_hash' => null,
            'reset_code_expires_at' => null,
            'reset_attempts' => 0,
        ])->save();

        return response()->json([
            'data' => ['reset' => true],
        ]);
    }

    /** @return array<string, mixed> */
    private function validatePayload(Request $request, array $additionalRules = []): array
    {
        return $this->validateInstallationPayload($request, [
            'access_code' => ['required', 'string', 'min:4', 'max:12', 'regex:/^[A-Za-z0-9]+$/'],
            ...$additionalRules,
        ]);
    }

    /** @return array<string, mixed> */
    private function validateInstallationPayload(Request $request, array $additionalRules = []): array
    {
        return $request->validate([
            'school_id' => ['required', 'uuid', 'exists:schools,id'],
            'installation_id' => ['required', 'uuid'],
            ...$additionalRules,
        ]);
    }

    /** @param array<string, mixed> $validated */
    private function credentialFor(array $validated): ?CoverAccessCredential
    {
        return CoverAccessCredential::query()
            ->where('school_id', $validated['school_id'])
            ->where('installation_id', $validated['installation_id'])
            ->first();
    }

    /** @param array<string, mixed> $validated */
    private function hashResetCode(array $validated, string $resetCode): string
    {
        return hash_hmac(
            'sha256',
            'cover-reset|'.$resetCode.'|'.$validated['school_id'].'|'.$validated['installation_id'],
            (string) config('app.key')
        );
    }

    /** @param array{school_id: string, installation_id: string, access_code: string} $validated */
    private function hashCode(array $validated): string
    {
        return hash_hmac(
            'sha256',
            strtoupper($validated['access_code']).'|'.$validated['school_id'].'|'.$validated['installation_id'],
            (string) config('app.key')
        );
    }
}
