<?php

namespace App\Models;

use Database\Factories\SchoolFactory;
use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Concerns\HasUuids;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\HasMany;

#[Fillable(['name', 'code', 'testimony_threshold'])]
class School extends Model
{
    /** @use HasFactory<SchoolFactory> */
    use HasFactory, HasUuids;

    public function encryptedReports(): HasMany
    {
        return $this->hasMany(EncryptedReport::class);
    }

    public function caseFiles(): HasMany
    {
        return $this->hasMany(CaseFile::class);
    }

    public function referents(): HasMany
    {
        return $this->hasMany(Referent::class);
    }

    public function enrollmentCodes(): HasMany
    {
        return $this->hasMany(EnrollmentCode::class);
    }

    public function anonymousSessions(): HasMany
    {
        return $this->hasMany(AnonymousSession::class);
    }

    protected function casts(): array
    {
        return [
            'testimony_threshold' => 'integer',
        ];
    }
}
