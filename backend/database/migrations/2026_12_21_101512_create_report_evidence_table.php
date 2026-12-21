<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('report_evidence', function (Blueprint $table): void {
            $table->uuid('id')->primary();
            $table->foreignUuid('encrypted_report_id')->constrained()->cascadeOnDelete();
            $table->string('client_evidence_id');
            $table->string('media_type', 20);
            $table->longText('encrypted_metadata')->nullable();
            $table->string('ciphertext_reference');
            $table->string('evidence_commitment', 64);
            $table->unsignedBigInteger('size_bytes');
            $table->unsignedInteger('chunk_count')->default(1);
            $table->timestamps();

            $table->unique(['encrypted_report_id', 'client_evidence_id']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('report_evidence');
    }
};
