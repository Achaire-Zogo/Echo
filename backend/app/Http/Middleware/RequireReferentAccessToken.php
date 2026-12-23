<?php

namespace App\Http\Middleware;

use App\Models\ReferentAccessToken;
use Closure;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

class RequireReferentAccessToken
{
    public function handle(Request $request, Closure $next): Response
    {
        $providedToken = $request->bearerToken();

        if (! is_string($providedToken) || strlen($providedToken) < 32) {
            return response()->json(['message' => 'Référent non authentifié.'], 401);
        }

        $accessToken = ReferentAccessToken::query()
            ->with('referent.school')
            ->where('token_hash', hash('sha256', $providedToken))
            ->whereNull('revoked_at')
            ->where(fn (Builder $query) => $query
                ->whereNull('expires_at')
                ->orWhere('expires_at', '>', now()))
            ->first();

        if ($accessToken === null || ! $accessToken->referent->is_active) {
            return response()->json(['message' => 'Jeton référent invalide.'], 401);
        }

        $request->attributes->set('declicReferent', $accessToken->referent);
        $request->attributes->set('declicSchool', $accessToken->referent->school);

        return $next($request);
    }
}
