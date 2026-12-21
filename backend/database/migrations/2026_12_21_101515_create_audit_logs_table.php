<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('audit_logs', function (Blueprint $table): void {
            $table->uuid('id')->primary();
            $table->unsignedBigInteger('sequence')->unique();
            $table->foreignUuid('school_id')->nullable()->constrained()->nullOnDelete();
            $table->nullableUuidMorphs('auditable');
            $table->string('event');
            $table->json('context')->nullable();
            $table->longText('canonical_payload');
            $table->string('previous_hash', 64);
            $table->string('entry_hash', 64)->index();
            $table->timestamp('created_at')->useCurrent();

            $table->index(['school_id', 'event']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('audit_logs');
    }
};
