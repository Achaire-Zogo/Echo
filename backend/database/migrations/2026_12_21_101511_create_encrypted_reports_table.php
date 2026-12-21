<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('encrypted_reports', function (Blueprint $table): void {
            $table->uuid('id')->primary();
            $table->foreignUuid('school_id')->constrained()->cascadeOnDelete();
            $table->string('client_report_id');
            $table->longText('encrypted_payload');
            $table->string('payload_nonce')->nullable();
            $table->json('wrapped_keys');
            $table->string('correlation_fingerprint', 64)->index();
            $table->string('content_commitment', 64);
            $table->string('urgency_level', 20)->index();
            $table->string('status', 20)->default('sealed')->index();
            $table->timestamp('client_created_at');
            $table->timestamp('received_at')->useCurrent();
            $table->timestamp('threshold_reached_at')->nullable();
            $table->timestamps();

            $table->unique(['school_id', 'client_report_id']);
            $table->index(['school_id', 'correlation_fingerprint']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('encrypted_reports');
    }
};
