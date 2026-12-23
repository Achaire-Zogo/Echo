<?php

namespace App\Http\Controllers\Dashboard;

use App\Enums\CaseStatus;
use App\Enums\ReportStatus;
use App\Enums\ReportUrgency;
use App\Models\AuditLog;
use App\Models\CaseFile;
use App\Models\EncryptedReport;
use App\Models\ReferentKey;
use App\Models\ReportEvidence;
use App\Models\School;
use App\Services\AuditTrailService;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Http\Request;
use Illuminate\View\View;

class DashboardController
{
    public function __construct(public AuditTrailService $auditTrailService) {}

    public function index(Request $request): View
    {
        $school = $request->attributes->get('declicSchool');
        $referent = $request->attributes->get('declicReferent');
        abort_unless($school instanceof School, 403);

        $caseFiles = CaseFile::query()
            ->whereBelongsTo($school)
            ->latest('opened_at')
            ->paginate(8);
        $statusCounts = CaseFile::query()
            ->whereBelongsTo($school)
            ->selectRaw('status, count(*) as aggregate')
            ->groupBy('status')
            ->pluck('aggregate', 'status');
        $reportStatusCounts = EncryptedReport::query()
            ->whereBelongsTo($school)
            ->selectRaw('status, count(*) as aggregate')
            ->groupBy('status')
            ->pluck('aggregate', 'status');

        $statistics = [
            'total_cases' => (int) $statusCounts->sum(),
            'new_cases' => (int) $statusCounts->get(CaseStatus::New->value, 0),
            'active_cases' => (int) $statusCounts->except(CaseStatus::Closed->value)->sum(),
            'immediate_cases' => CaseFile::query()
                ->whereBelongsTo($school)
                ->where('urgency_level', ReportUrgency::Immediate->value)
                ->where('status', '!=', CaseStatus::Closed->value)
                ->count(),
            'sealed_reports' => (int) $reportStatusCounts->get(ReportStatus::Sealed->value, 0),
            'released_reports' => (int) $reportStatusCounts->get(ReportStatus::Released->value, 0),
            'reports_this_week' => EncryptedReport::query()
                ->whereBelongsTo($school)
                ->where('received_at', '>=', now()->subWeek())
                ->count(),
            'evidence_count' => ReportEvidence::query()
                ->whereHas(
                    'encryptedReport',
                    fn (Builder $query) => $query->whereBelongsTo($school),
                )
                ->count(),
            'active_keys' => ReferentKey::query()
                ->whereHas(
                    'referent',
                    fn (Builder $query) => $query
                        ->whereBelongsTo($school)
                        ->where('is_active', true),
                )
                ->whereNull('revoked_at')
                ->count(),
        ];

        $reportCountsByFingerprint = EncryptedReport::query()
            ->whereBelongsTo($school)
            ->selectRaw('correlation_fingerprint, count(*) as aggregate')
            ->groupBy('correlation_fingerprint')
            ->pluck('aggregate', 'correlation_fingerprint');

        return view('dashboard.index', [
            'referent' => $referent,
            'school' => $school,
            'caseFiles' => $caseFiles,
            'statistics' => $statistics,
            'statusCounts' => $statusCounts,
            'reportCountsByFingerprint' => $reportCountsByFingerprint,
            'auditEntries' => AuditLog::query()
                ->whereBelongsTo($school)
                ->latest('sequence')
                ->limit(7)
                ->get(),
            'auditChainValid' => $this->auditTrailService->verifyChain(),
        ]);
    }
}
