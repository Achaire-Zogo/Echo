<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Requests\UpdateCaseStatusRequest;
use App\Http\Resources\ReferentCaseResource;
use App\Models\CaseFile;
use App\Models\School;
use App\Services\AuditTrailService;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;
use Illuminate\Support\Facades\DB;

class ReferentCaseController
{
    public function __construct(public AuditTrailService $auditTrailService) {}

    public function index(Request $request): AnonymousResourceCollection
    {
        $school = $request->attributes->get('declicSchool');
        abort_unless($school instanceof School, 403);

        $caseFiles = CaseFile::query()
            ->with('school')
            ->whereBelongsTo($school)
            ->latest('opened_at')
            ->paginate(15);

        return ReferentCaseResource::collection($caseFiles);
    }

    public function update(UpdateCaseStatusRequest $request, CaseFile $caseFile): ReferentCaseResource
    {
        $this->ensureCaseFileBelongsToReferentSchool($request, $caseFile);
        $validated = $request->validated();

        DB::transaction(function () use ($caseFile, $validated): void {
            $previousStatus = $caseFile->status;

            $caseFile->forceFill(['status' => $validated['status']])->save();
            $caseFile->statusEvents()->create([
                'status' => $validated['status'],
                'note_ciphertext' => $validated['note_ciphertext'] ?? null,
                'actor_label' => 'referent',
            ]);

            $this->auditTrailService->record(
                event: 'case_status.changed',
                school: $caseFile->school,
                auditable: $caseFile,
                context: [
                    'previous_status' => $previousStatus->value,
                    'new_status' => $validated['status'],
                ],
            );
        });

        return new ReferentCaseResource(
            $caseFile->refresh()->load(['school', 'statusEvents' => fn ($query) => $query->latest('created_at')]),
        );
    }

    public function show(Request $request, CaseFile $caseFile): ReferentCaseResource
    {
        $this->ensureCaseFileBelongsToReferentSchool($request, $caseFile);

        return new ReferentCaseResource(
            $caseFile->load(['school', 'statusEvents' => fn ($query) => $query->latest('created_at')]),
        );
    }

    private function ensureCaseFileBelongsToReferentSchool(Request $request, CaseFile $caseFile): void
    {
        $school = $request->attributes->get('declicSchool');

        abort_unless(
            $school instanceof School && $caseFile->school_id === $school->id,
            404,
        );
    }
}
