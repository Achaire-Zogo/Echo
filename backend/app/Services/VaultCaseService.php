<?php

namespace App\Services;

use App\Enums\CaseStatus;
use App\Enums\ReportStatus;
use App\Enums\ReportUrgency;
use App\Models\CaseFile;
use App\Models\EncryptedReport;

class VaultCaseService
{
    public function __construct(public AuditTrailService $auditTrailService) {}

    public function evaluate(EncryptedReport $report): ?CaseFile
    {
        $report->loadMissing('school');
        $school = $report->school;
        $independentVoiceCount = EncryptedReport::query()
            ->whereBelongsTo($school)
            ->where('correlation_fingerprint', $report->correlation_fingerprint)
            ->whereNotNull('anonymous_voice_key')
            ->distinct()
            ->count('anonymous_voice_key');

        $shouldOpen = $report->urgency_level === ReportUrgency::Immediate
            || $independentVoiceCount >= $school->testimony_threshold;

        if (! $shouldOpen) {
            return null;
        }

        $hasImmediateReport = EncryptedReport::query()
            ->whereBelongsTo($school)
            ->where('correlation_fingerprint', $report->correlation_fingerprint)
            ->where('urgency_level', ReportUrgency::Immediate->value)
            ->exists();

        $hasSeriousReport = EncryptedReport::query()
            ->whereBelongsTo($school)
            ->where('correlation_fingerprint', $report->correlation_fingerprint)
            ->where('urgency_level', ReportUrgency::Serious->value)
            ->exists();

        $highestUrgency = match (true) {
            $hasImmediateReport => ReportUrgency::Immediate,
            $hasSeriousReport => ReportUrgency::Serious,
            default => ReportUrgency::Standard,
        };

        $caseFile = CaseFile::firstOrCreate(
            [
                'school_id' => $school->getKey(),
                'correlation_fingerprint' => $report->correlation_fingerprint,
            ],
            [
                'status' => CaseStatus::New,
                'urgency_level' => $highestUrgency,
                'voice_count' => $independentVoiceCount,
                'opened_at' => now(),
            ],
        );

        if ($caseFile->wasRecentlyCreated) {
            $caseFile->statusEvents()->create([
                'status' => CaseStatus::New,
                'actor_label' => 'system',
            ]);

            $this->auditTrailService->record(
                event: 'case_file.opened',
                school: $school,
                auditable: $caseFile,
                context: [
                    'independent_voice_count' => $independentVoiceCount,
                    'trigger' => $report->urgency_level === ReportUrgency::Immediate ? 'immediate' : 'threshold',
                ],
            );
        }

        $caseFile->forceFill([
            'voice_count' => $independentVoiceCount,
            'urgency_level' => $highestUrgency,
        ])->save();

        EncryptedReport::query()
            ->whereBelongsTo($school)
            ->where('correlation_fingerprint', $report->correlation_fingerprint)
            ->update([
                'status' => ReportStatus::Released->value,
                'threshold_reached_at' => now(),
            ]);

        return $caseFile->refresh();
    }
}
