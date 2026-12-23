<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Requests\StoreReportEvidenceRequest;
use App\Http\Resources\ReportEvidenceResource;
use App\Models\EncryptedReport;
use App\Models\ReportEvidence;
use App\Models\School;
use App\Services\AuditTrailService;
use Illuminate\Http\JsonResponse;
use Illuminate\Support\Facades\DB;

class ReportEvidenceController
{
    public function __construct(public AuditTrailService $auditTrailService) {}

    public function store(StoreReportEvidenceRequest $request, EncryptedReport $report): JsonResponse
    {
        $validated = $request->validated();
        $anonymousSchool = $request->attributes->get('declicAnonymousSchool');

        abort_unless(
            $anonymousSchool instanceof School && $anonymousSchool->id === $report->school_id,
            404,
        );

        $existingEvidence = ReportEvidence::query()
            ->whereBelongsTo($report, 'encryptedReport')
            ->where('client_evidence_id', $validated['client_evidence_id'])
            ->first();

        if ($existingEvidence !== null) {
            return (new ReportEvidenceResource($existingEvidence))
                ->response()
                ->setStatusCode(202);
        }

        $evidence = DB::transaction(function () use ($report, $validated): ReportEvidence {
            $evidence = $report->evidence()->create($validated);

            $this->auditTrailService->record(
                event: 'report_evidence.received',
                school: $report->school,
                auditable: $evidence,
                context: [
                    'encrypted_report_id' => $report->getKey(),
                    'media_type' => $evidence->media_type->value,
                    'evidence_commitment' => $evidence->evidence_commitment,
                ],
            );

            return $evidence;
        });

        return (new ReportEvidenceResource($evidence))
            ->response()
            ->setStatusCode(201);
    }
}
