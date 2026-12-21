<?php

use App\Http\Controllers\Dashboard\DashboardAuthController;
use App\Http\Controllers\Dashboard\DashboardCaseController;
use App\Http\Controllers\Dashboard\DashboardCaseStatusController;
use App\Http\Controllers\Dashboard\DashboardController;
use Illuminate\Support\Facades\Route;

Route::redirect('/', '/dashboard');

Route::get('referent/login', [DashboardAuthController::class, 'create'])
    ->name('dashboard.login');
Route::post('referent/login', [DashboardAuthController::class, 'store'])
    ->middleware('throttle:6,1')
    ->name('dashboard.login.store');

Route::middleware('referent.dashboard')->prefix('dashboard')->name('dashboard.')->group(function (): void {
    Route::get('/', [DashboardController::class, 'index'])->name('index');
    Route::post('logout', [DashboardAuthController::class, 'destroy'])->name('logout');
    Route::get('cases/{caseFile}', [DashboardCaseController::class, 'show'])->name('cases.show');
    Route::post('cases/{caseFile}/status', [DashboardCaseStatusController::class, 'update'])
        ->middleware('throttle:20,1')
        ->name('cases.status.update');
});
