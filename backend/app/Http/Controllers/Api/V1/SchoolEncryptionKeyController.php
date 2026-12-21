<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Resources\ReferentKeyResource;
use App\Models\ReferentKey;
use App\Models\School;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;

class SchoolEncryptionKeyController
{
    public function __invoke(School $school): AnonymousResourceCollection
    {
        $keys = ReferentKey::query()
            ->with('referent')
            ->whereHas('referent', fn (Builder $query) => $query
                ->whereBelongsTo($school)
                ->where('is_active', true))
            ->whereNull('revoked_at')
            ->where('valid_from', '<=', now())
            ->where(fn (Builder $query) => $query
                ->whereNull('valid_until')
                ->orWhere('valid_until', '>', now()))
            ->orderBy('key_version')
            ->get();

        return ReferentKeyResource::collection($keys);
    }
}
