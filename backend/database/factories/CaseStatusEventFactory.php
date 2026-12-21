<?php

namespace Database\Factories;

use App\Enums\CaseStatus;
use App\Models\CaseFile;
use App\Models\CaseStatusEvent;
use Illuminate\Database\Eloquent\Factories\Factory;

/** @extends Factory<CaseStatusEvent> */
class CaseStatusEventFactory extends Factory
{
    protected $model = CaseStatusEvent::class;

    public function definition(): array
    {
        return [
            'case_file_id' => CaseFile::factory(),
            'status' => CaseStatus::New,
            'note_ciphertext' => null,
            'actor_label' => 'system',
        ];
    }
}
