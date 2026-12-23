<?php

namespace App\Http\Middleware;

use App\Models\AnonymousSession;
use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

class RequireAnonymousAccessToken
{
    public function handle(Request $request, Closure $next): Response
    {
        $providedToken = $request->bearerToken();

        if (! is_string($providedToken) || strlen($providedToken) !== 64 || ! ctype_xdigit($providedToken)) {
            return response()->json(['message' => 'Session anonyme requise.'], 401);
        }

        $session = AnonymousSession::query()
            ->with('school')
            ->where('token_hash', hash('sha256', $providedToken))
            ->whereNull('revoked_at')
            ->where('expires_at', '>', now())
            ->first();

        if ($session === null) {
            return response()->json(['message' => 'Session anonyme invalide ou expirée.'], 401);
        }

        $request->attributes->set('declicAnonymousSession', $session);
        $request->attributes->set('declicAnonymousSchool', $session->school);

        return $next($request);
    }
}
