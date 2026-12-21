<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('encrypted_reports', function (Blueprint $table): void {
            $table->string('anonymous_voice_key', 64)->nullable()->after('school_id');
            $table->index(['correlation_fingerprint', 'anonymous_voice_key']);
        });
    }

    public function down(): void
    {
        Schema::table('encrypted_reports', function (Blueprint $table): void {
            $table->dropIndex(['correlation_fingerprint', 'anonymous_voice_key']);
            $table->dropColumn('anonymous_voice_key');
        });
    }
};
