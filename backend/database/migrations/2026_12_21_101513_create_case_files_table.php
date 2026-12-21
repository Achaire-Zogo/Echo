<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('case_files', function (Blueprint $table): void {
            $table->uuid('id')->primary();
            $table->foreignUuid('school_id')->constrained()->cascadeOnDelete();
            $table->string('correlation_fingerprint', 64);
            $table->string('status', 20)->default('new')->index();
            $table->string('urgency_level', 20)->index();
            $table->unsignedInteger('report_count')->default(0);
            $table->timestamp('opened_at')->useCurrent();
            $table->timestamps();

            $table->unique(['school_id', 'correlation_fingerprint']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('case_files');
    }
};
