<?php

use App\Http\Controllers\Api\V1\CoverAccessController;
use App\Http\Controllers\Api\V1\EncryptedReportController;
use App\Http\Controllers\Api\V1\EnrollmentExchangeController;
use App\Http\Controllers\Api\V1\HealthController;
use App\Http\Controllers\Api\V1\ReferentCaseController;
use App\Http\Controllers\Api\V1\ReportEvidenceController;
use App\Http\Controllers\Api\V1\SchoolDirectoryController;
use App\Http\Controllers\Api\V1\SchoolEncryptionKeyController;
use Illuminate\Support\Facades\Route;

Route::prefix('v1')->group(function (): void {
    Route::get('health', HealthController::class)->name('api.v1.health');

    Route::get('schools', SchoolDirectoryController::class)
        ->middleware('throttle:30,1')
        ->name('api.v1.schools.index');

    Route::get('schools/{school}/encryption-keys', SchoolEncryptionKeyController::class)
        ->name('api.v1.schools.encryption-keys');

    Route::post('enrollment/exchange', EnrollmentExchangeController::class)
        ->middleware('throttle:10,1')
        ->name('api.v1.enrollment.exchange');

    Route::post('cover-access/register', [CoverAccessController::class, 'register'])
        ->middleware('throttle:8,1')
        ->name('api.v1.cover-access.register');

    Route::post('cover-access/verify', [CoverAccessController::class, 'verify'])
        ->middleware('throttle:12,1')
        ->name('api.v1.cover-access.verify');

    Route::post('cover-access/recovery-email', [CoverAccessController::class, 'updateRecoveryEmail'])
        ->middleware('throttle:8,1')
        ->name('api.v1.cover-access.recovery-email');

    Route::post('cover-access/recovery/request', [CoverAccessController::class, 'requestResetCode'])
        ->middleware('throttle:4,1')
        ->name('api.v1.cover-access.recovery.request');

    Route::post('cover-access/recovery/consume', [CoverAccessController::class, 'consumeResetCode'])
        ->middleware('throttle:8,1')
        ->name('api.v1.cover-access.recovery.consume');

    Route::post('reports', [EncryptedReportController::class, 'store'])
        ->middleware(['throttle:20,1', 'anonymous.access'])
        ->name('api.v1.reports.store');

    Route::post('reports/{report}/evidence', [ReportEvidenceController::class, 'store'])
        ->middleware(['throttle:40,1', 'anonymous.access'])
        ->name('api.v1.reports.evidence.store');

    Route::middleware(['throttle:20,1', 'referent.access'])->prefix('referent')->group(function (): void {
        Route::get('cases', [ReferentCaseController::class, 'index'])
            ->name('api.v1.referent.cases.index');
        Route::get('cases/{caseFile}', [ReferentCaseController::class, 'show'])
            ->name('api.v1.referent.cases.show');
        Route::post('cases/{caseFile}/status', [ReferentCaseController::class, 'update'])
            ->name('api.v1.referent.cases.status.update');
    });
});
