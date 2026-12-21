<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('referent_keys', function (Blueprint $table): void {
            $table->uuid('id')->primary();
            $table->foreignUuid('referent_id')->constrained()->cascadeOnDelete();
            $table->string('algorithm', 100);
            $table->text('public_key');
            $table->unsignedInteger('key_version');
            $table->timestamp('valid_from');
            $table->timestamp('valid_until')->nullable();
            $table->timestamp('revoked_at')->nullable();
            $table->timestamps();

            $table->unique(['referent_id', 'key_version']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('referent_keys');
    }
};
