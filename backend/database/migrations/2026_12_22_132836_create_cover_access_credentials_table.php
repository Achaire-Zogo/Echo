<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('cover_access_credentials', function (Blueprint $table): void {
            $table->uuid('id')->primary();
            $table->foreignUuid('school_id')->constrained()->cascadeOnDelete();
            $table->uuid('installation_id');
            $table->string('code_hash', 64);
            $table->timestamps();

            $table->unique(['school_id', 'installation_id']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('cover_access_credentials');
    }
};
