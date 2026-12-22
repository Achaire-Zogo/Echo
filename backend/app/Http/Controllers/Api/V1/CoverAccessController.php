<?php

namespace App\Http\Controllers\Api\V1;

use App\Models\CoverAccessCredential;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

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

    /** @return array{school_id: string, installation_id: string, access_code: string} */
    private function validatePayload(Request $request): array
    {
        return $request->validate([
            'school_id' => ['required', 'uuid', 'exists:schools,id'],
            'installation_id' => ['required', 'uuid'],
            'access_code' => ['required', 'string', 'min:4', 'max:12', 'regex:/^[A-Za-z0-9]+$/'],
        ]);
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
