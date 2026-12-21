<?php

namespace App\Http\Middleware;

use Closure;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

class RequireReferentAccessToken
{
    public function handle(Request $request, Closure $next): Response|JsonResponse
    {
        $configuredToken = config('echo.referent_access_token');
        $providedToken = $request->bearerToken();

        if (! is_string($configuredToken) || $configuredToken === '' || ! is_string($providedToken)) {
            return response()->json(['message' => 'Référent non authentifié.'], 401);
        }

        $configuredHash = hash('sha256', $configuredToken);
        $providedHash = hash('sha256', $providedToken);

        if (! hash_equals($configuredHash, $providedHash)) {
            return response()->json(['message' => 'Jeton référent invalide.'], 401);
        }

        return $next($request);
    }
}
