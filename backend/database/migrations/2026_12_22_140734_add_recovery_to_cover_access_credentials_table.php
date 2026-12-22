<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('cover_access_credentials', function (Blueprint $table): void {
            $table->text('recovery_email')->nullable()->after('code_hash');
            $table->timestamp('recovery_email_set_at')->nullable()->after('recovery_email');
            $table->string('reset_code_hash', 64)->nullable()->after('recovery_email_set_at');
            $table->timestamp('reset_code_expires_at')->nullable()->after('reset_code_hash');
            $table->unsignedTinyInteger('reset_attempts')->default(0)->after('reset_code_expires_at');
        });
    }

    public function down(): void
    {
        Schema::table('cover_access_credentials', function (Blueprint $table): void {
            $table->dropColumn([
                'recovery_email',
                'recovery_email_set_at',
                'reset_code_hash',
                'reset_code_expires_at',
                'reset_attempts',
            ]);
        });
    }
};
