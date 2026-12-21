<?php

use App\Http\Middleware\RequireAnonymousAccessToken;
use App\Http\Middleware\RequireReferentAccessToken;
use App\Http\Middleware\RequireReferentDashboardSession;
use Illuminate\Foundation\Application;
use Illuminate\Foundation\Configuration\Exceptions;
use Illuminate\Foundation\Configuration\Middleware;
use Illuminate\Http\Request;

return Application::configure(basePath: dirname(__DIR__))
    ->withRouting(
        web: __DIR__.'/../routes/web.php',
        api: __DIR__.'/../routes/api.php',
        commands: __DIR__.'/../routes/console.php',
        health: '/up',
    )
    ->withMiddleware(function (Middleware $middleware): void {
        $middleware->alias([
            'anonymous.access' => RequireAnonymousAccessToken::class,
            'referent.access' => RequireReferentAccessToken::class,
            'referent.dashboard' => RequireReferentDashboardSession::class,
        ]);
    })
    ->withExceptions(function (Exceptions $exceptions): void {
        $exceptions->shouldRenderJsonWhen(
            fn (Request $request) => $request->is('api/*') || $request->expectsJson(),
        );
    })->create();
