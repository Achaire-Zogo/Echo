<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Resources\ReferentCaseResource;
use App\Models\CaseFile;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;

class ReferentCaseController
{
    public function index(): AnonymousResourceCollection
    {
        $caseFiles = CaseFile::query()
            ->with('school')
            ->latest('opened_at')
            ->paginate(15);

        return ReferentCaseResource::collection($caseFiles);
    }

    public function show(CaseFile $caseFile): ReferentCaseResource
    {
        return new ReferentCaseResource(
            $caseFile->load(['school', 'statusEvents' => fn ($query) => $query->latest('created_at')]),
        );
    }
}
