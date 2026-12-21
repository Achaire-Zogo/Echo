<?php

namespace App\Http\Requests;

use App\Enums\EvidenceMediaType;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class StoreReportEvidenceRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    protected function prepareForValidation(): void
    {
        if (is_string($this->input('evidence_commitment'))) {
            $this->merge([
                'evidence_commitment' => strtolower($this->input('evidence_commitment')),
            ]);
        }
    }

    /** @return array<string, mixed> */
    public function rules(): array
    {
        return [
            'client_evidence_id' => ['required', 'uuid'],
            'media_type' => ['required', Rule::enum(EvidenceMediaType::class)],
            'encrypted_metadata' => ['nullable', 'string', 'max:100000'],
            'ciphertext_reference' => ['required', 'string', 'max:1024'],
            'evidence_commitment' => ['required', 'string', 'size:64', 'regex:/^[a-f0-9]{64}$/i'],
            'size_bytes' => ['required', 'integer', 'min:1', 'max:524288000'],
            'chunk_count' => ['required', 'integer', 'min:1', 'max:10000'],
        ];
    }
}
