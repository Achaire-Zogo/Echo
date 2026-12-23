<?php

namespace App\Http\Controllers\Dashboard;

use App\Models\AuditLog;
use App\Models\CaseFile;
use App\Models\EncryptedReport;
use App\Models\School;
use App\Services\AuditTrailService;
use Illuminate\Http\Request;
use Illuminate\View\View;

class DashboardCaseController
{
    public function __construct(public AuditTrailService $auditTrailService) {}

    public function show(Request $request, CaseFile $caseFile): View
    {
        $school = $request->attributes->get('declicSchool');
        $referent = $request->attributes->get('declicReferent');
        abort_unless($school instanceof School && $caseFile->school_id === $school->id, 404);

        $this->auditTrailService->record(
            event: 'case_file.viewed',
            school: $school,
            auditable: $caseFile,
            context: [
                'referent_id' => $referent?->id,
                'referent_type' => $referent?->type->value,
            ],
        );

        $reports = EncryptedReport::query()
            ->select([
                'id',
                'school_id',
                'client_report_id',
                'encrypted_payload',
                'wrapped_keys',
                'payload_nonce',
                'correlation_fingerprint',
                'content_commitment',
                'urgency_level',
                'status',
                'client_created_at',
                'received_at',
                'threshold_reached_at',
                'created_at',
                'updated_at',
            ])
            ->withCount('evidence')
            ->with(['evidence' => fn ($query) => $query->oldest('created_at')])
            ->whereBelongsTo($school)
            ->where('correlation_fingerprint', $caseFile->correlation_fingerprint)
            ->oldest('received_at')
            ->get();

        return view('dashboard.cases.show', [
            'referent' => $referent,
            'school' => $school,
            'caseFile' => $caseFile->load([
                'statusEvents' => fn ($query) => $query->oldest('created_at'),
            ]),
            'reports' => $reports,
            'envelopes' => $reports->mapWithKeys(fn (EncryptedReport $report) => [
                $report->id => [
                    'encrypted_payload' => $report->encrypted_payload,
                    'wrapped_keys' => $report->wrapped_keys,
                    'content_commitment' => $report->content_commitment,
                ],
            ])->all(),
            'auditEntries' => AuditLog::query()
                ->whereBelongsTo($school)
                ->latest('sequence')
                ->limit(10)
                ->get(),
        ]);
    }
}
