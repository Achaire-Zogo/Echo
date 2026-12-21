<?php

use App\Http\Controllers\Api\V1\EncryptedReportController;
use App\Http\Controllers\Api\V1\HealthController;
use App\Http\Controllers\Api\V1\ReferentCaseController;
use App\Http\Controllers\Api\V1\ReportEvidenceController;
use App\Http\Controllers\Api\V1\SchoolEncryptionKeyController;
use Illuminate\Support\Facades\Route;

Route::prefix('v1')->group(function (): void {
    Route::get('health', HealthController::class)->name('api.v1.health');

    Route::get('schools/{school}/encryption-keys', SchoolEncryptionKeyController::class)
        ->name('api.v1.schools.encryption-keys');

    Route::post('reports', [EncryptedReportController::class, 'store'])
        ->middleware('throttle:20,1')
        ->name('api.v1.reports.store');

    Route::post('reports/{report}/evidence', [ReportEvidenceController::class, 'store'])
        ->middleware('throttle:40,1')
        ->name('api.v1.reports.evidence.store');

    Route::middleware('referent.access')->prefix('referent')->group(function (): void {
        Route::get('cases', [ReferentCaseController::class, 'index'])
            ->name('api.v1.referent.cases.index');
        Route::get('cases/{caseFile}', [ReferentCaseController::class, 'show'])
            ->name('api.v1.referent.cases.show');
    });
});
