<?php

namespace App\Http\Controllers\Dashboard;

use App\Models\ReferentAccessToken;
use App\Services\AuditTrailService;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\View\View;

class DashboardAuthController
{
    public function __construct(public AuditTrailService $auditTrailService) {}

    public function create(Request $request): View|RedirectResponse
    {
        if ($request->session()->has('declic_dashboard_referent_id')) {
            return redirect()->route('dashboard.index');
        }

        return view('dashboard.login');
    }

    public function store(Request $request): RedirectResponse
    {
        $validated = $request->validate([
            'token' => ['required', 'string', 'min:32', 'max:128'],
        ]);

        $tokenHash = hash('sha256', $validated['token']);
        $accessToken = ReferentAccessToken::query()
            ->with('referent.school')
            ->where('token_hash', $tokenHash)
            ->whereNull('revoked_at')
            ->where(fn (Builder $query) => $query
                ->whereNull('expires_at')
                ->orWhere('expires_at', '>', now()))
            ->first();

        if ($accessToken === null || ! $accessToken->referent->is_active) {
            return back()
                ->withErrors(['token' => 'Jeton référent invalide, expiré ou révoqué.'])
                ->onlyInput('token');
        }

        $accessToken->forceFill(['last_used_at' => now()])->save();
        $request->session()->regenerate();
        $request->session()->put([
            'declic_dashboard_referent_id' => $accessToken->referent_id,
            'declic_dashboard_token_hash' => $tokenHash,
        ]);

        $this->auditTrailService->record(
            event: 'referent_dashboard.login',
            school: $accessToken->referent->school,
            auditable: $accessToken->referent,
            context: [
                'referent_type' => $accessToken->referent->type->value,
                'token_name' => $accessToken->name,
            ],
        );

        return redirect()->intended(route('dashboard.index'));
    }

    public function destroy(Request $request): RedirectResponse
    {
        $referent = $request->attributes->get('declicReferent');
        $school = $request->attributes->get('declicSchool');

        if ($referent !== null && $school !== null) {
            $this->auditTrailService->record(
                event: 'referent_dashboard.logout',
                school: $school,
                auditable: $referent,
            );
        }

        $request->session()->invalidate();
        $request->session()->regenerateToken();

        return redirect()->route('dashboard.login');
    }
}
