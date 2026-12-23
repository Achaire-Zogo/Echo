<?php

namespace App\Http\Controllers\Api\V1;

use App\Models\School;
use Illuminate\Http\JsonResponse;

class SchoolDirectoryController
{
    public function __invoke(): JsonResponse
    {
        $schools = School::query()
            ->orderBy('name')
            ->get(['id', 'code', 'name'])
            ->map(fn (School $school): array => [
                'id' => $school->id,
                'code' => $school->code,
                'name' => $school->name,
            ])
            ->all();

        return response()->json(['data' => $schools]);
    }
}
