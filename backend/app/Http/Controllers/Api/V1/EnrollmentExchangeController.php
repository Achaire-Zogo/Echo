<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Requests\ExchangeEnrollmentCodeRequest;
use App\Models\AnonymousSession;
use App\Models\EnrollmentCode;
use App\Services\AuditTrailService;
use Illuminate\Http\JsonResponse;
use Illuminate\Support\Facades\DB;

class EnrollmentExchangeController
{
    public function __construct(public AuditTrailService $auditTrailService) {}

    public function __invoke(ExchangeEnrollmentCodeRequest $request): JsonResponse
    {
        $validated = $request->validated();

        return DB::transaction(function () use ($validated): JsonResponse {
            $enrollmentCode = EnrollmentCode::query()
                ->with('school')
                ->where('school_id', $validated['school_id'])
                ->where('code_hash', hash('sha256', $validated['enrollment_code']))
                ->lockForUpdate()
                ->first();

            if ($enrollmentCode === null || ! $enrollmentCode->isUsable()) {
                return response()->json([
                    'message' => 'Code d’inscription invalide ou expiré.',
                ], 410);
            }

            $enrollmentCode->forceFill([
                'use_count' => $enrollmentCode->use_count + 1,
            ])->save();

            $anonymousToken = bin2hex(random_bytes(32));
            $expiresAt = now()->addDay();

            $session = AnonymousSession::create([
                'school_id' => $enrollmentCode->school_id,
                'token_hash' => hash('sha256', $anonymousToken),
                'expires_at' => $expiresAt,
            ]);

            $this->auditTrailService->record(
                event: 'anonymous_session.issued',
                school: $enrollmentCode->school,
                auditable: $session,
            );

            return response()->json([
                'anonymous_token' => $anonymousToken,
                'expires_at' => $expiresAt->toIso8601String(),
            ], 201);
        });
    }
}
