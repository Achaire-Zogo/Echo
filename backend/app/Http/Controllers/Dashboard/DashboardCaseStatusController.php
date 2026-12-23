<?php

namespace App\Http\Controllers\Dashboard;

use App\Http\Requests\UpdateCaseStatusRequest;
use App\Models\CaseFile;
use App\Models\School;
use App\Services\AuditTrailService;
use Illuminate\Http\RedirectResponse;
use Illuminate\Support\Facades\DB;

class DashboardCaseStatusController
{
    public function __construct(public AuditTrailService $auditTrailService) {}

    public function update(UpdateCaseStatusRequest $request, CaseFile $caseFile): RedirectResponse
    {
        $school = $request->attributes->get('declicSchool');
        abort_unless($school instanceof School && $caseFile->school_id === $school->id, 404);
        $validated = $request->validated();

        DB::transaction(function () use ($caseFile, $validated): void {
            $previousStatus = $caseFile->status;

            $caseFile->forceFill(['status' => $validated['status']])->save();
            $caseFile->statusEvents()->create([
                'status' => $validated['status'],
                'note_ciphertext' => $validated['note_ciphertext'] ?? null,
                'actor_label' => 'referent-dashboard',
            ]);

            $this->auditTrailService->record(
                event: 'case_status.changed',
                school: $caseFile->school,
                auditable: $caseFile,
                context: [
                    'previous_status' => $previousStatus->value,
                    'new_status' => $validated['status'],
                    'channel' => 'dashboard',
                ],
            );
        });

        return redirect()
            ->route('dashboard.cases.show', $caseFile)
            ->with('status', 'Le statut du dossier a été mis à jour.');
    }
}
