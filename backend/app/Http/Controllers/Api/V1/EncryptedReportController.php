<?php

namespace App\Http\Controllers\Api\V1;

use App\Enums\ReportStatus;
use App\Http\Requests\StoreEncryptedReportRequest;
use App\Http\Resources\EncryptedReportResource;
use App\Models\EncryptedReport;
use App\Models\School;
use App\Services\AuditTrailService;
use App\Services\VaultCaseService;
use Illuminate\Http\JsonResponse;
use Illuminate\Support\Facades\DB;

class EncryptedReportController
{
    public function __construct(
        public VaultCaseService $vaultCaseService,
        public AuditTrailService $auditTrailService,
    ) {}

    public function store(StoreEncryptedReportRequest $request): JsonResponse
    {
        $validated = $request->validated();
        $anonymousSchool = $request->attributes->get('declicAnonymousSchool');

        abort_unless(
            $anonymousSchool instanceof School && $anonymousSchool->id === $validated['school_id'],
            403,
            'Ce jeton anonyme ne correspond pas à cet établissement.',
        );

        $existingReport = EncryptedReport::query()
            ->where('school_id', $validated['school_id'])
            ->where('client_report_id', $validated['client_report_id'])
            ->first();

        if ($existingReport !== null) {
            return (new EncryptedReportResource($existingReport))
                ->response()
                ->setStatusCode(202);
        }

        $report = DB::transaction(function () use ($request, $validated): EncryptedReport {
            $report = EncryptedReport::create([
                ...$validated,
                'anonymous_voice_key' => hash('sha256', $request->attributes->get('declicAnonymousSession')?->id.'|'.$validated['correlation_fingerprint']),
                'status' => ReportStatus::Sealed,
                'received_at' => now(),
            ]);

            $this->auditTrailService->record(
                event: 'encrypted_report.received',
                school: $report->school,
                auditable: $report,
                context: [
                    'urgency_level' => $report->urgency_level->value,
                    'content_commitment' => $report->content_commitment,
                ],
            );

            $this->vaultCaseService->evaluate($report);

            return $report->refresh();
        });

        return (new EncryptedReportResource($report))
            ->response()
            ->setStatusCode(201);
    }
}
