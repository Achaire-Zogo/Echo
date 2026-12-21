<?php

namespace App\Http\Requests;

use App\Enums\ReportUrgency;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class StoreEncryptedReportRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    protected function prepareForValidation(): void
    {
        $normalized = [];

        foreach (['correlation_fingerprint', 'content_commitment'] as $field) {
            if (is_string($this->input($field))) {
                $normalized[$field] = strtolower($this->input($field));
            }
        }

        if ($normalized !== []) {
            $this->merge($normalized);
        }
    }

    /** @return array<string, mixed> */
    public function rules(): array
    {
        $hex64 = ['required', 'string', 'size:64', 'regex:/^[a-f0-9]{64}$/i'];

        return [
            'school_id' => ['required', 'uuid', 'exists:schools,id'],
            'client_report_id' => ['required', 'uuid'],
            'encrypted_payload' => ['required', 'string', 'max:2000000'],
            'payload_nonce' => ['nullable', 'string', 'max:255'],
            'wrapped_keys' => ['present', 'array'],
            'wrapped_keys.*.recipient_key_id' => ['required', 'uuid'],
            'wrapped_keys.*.wrapped_key' => ['required', 'string', 'max:4096'],
            'wrapped_keys.*.algorithm' => ['required', 'string', 'max:100'],
            'correlation_fingerprint' => $hex64,
            'content_commitment' => $hex64,
            'urgency_level' => ['required', Rule::enum(ReportUrgency::class)],
            'client_created_at' => ['required', 'date'],
        ];
    }
}
