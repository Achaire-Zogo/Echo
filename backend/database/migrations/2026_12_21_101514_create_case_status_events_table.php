<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('case_status_events', function (Blueprint $table): void {
            $table->uuid('id')->primary();
            $table->foreignUuid('case_file_id')->constrained()->cascadeOnDelete();
            $table->string('status', 20);
            $table->longText('note_ciphertext')->nullable();
            $table->string('actor_label')->nullable();
            $table->timestamp('created_at')->useCurrent();

            $table->index(['case_file_id', 'created_at']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('case_status_events');
    }
};
