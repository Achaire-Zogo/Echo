<?php

namespace App\Http\Middleware;

use App\Models\ReferentAccessToken;
use Closure;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

class RequireReferentDashboardSession
{
    public function handle(Request $request, Closure $next): Response
    {
        $referentId = $request->session()->get('declic_dashboard_referent_id');
        $tokenHash = $request->session()->get('declic_dashboard_token_hash');

        if (! is_string($referentId) || ! is_string($tokenHash)) {
            return redirect()->guest(route('dashboard.login'));
        }

        $accessToken = ReferentAccessToken::query()
            ->with('referent.school')
            ->where('referent_id', $referentId)
            ->where('token_hash', $tokenHash)
            ->whereNull('revoked_at')
            ->where(fn (Builder $query) => $query
                ->whereNull('expires_at')
                ->orWhere('expires_at', '>', now()))
            ->first();

        if ($accessToken === null || ! $accessToken->referent->is_active) {
            $request->session()->forget([
                'declic_dashboard_referent_id',
                'declic_dashboard_token_hash',
            ]);

            return redirect()
                ->route('dashboard.login')
                ->withErrors(['token' => 'Votre accès référent a expiré ou a été révoqué.']);
        }

        $request->attributes->set('declicReferent', $accessToken->referent);
        $request->attributes->set('declicSchool', $accessToken->referent->school);

        return $next($request);
    }
}
