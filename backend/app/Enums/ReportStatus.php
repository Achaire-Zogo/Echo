<?php

namespace App\Enums;

enum ReportStatus: string
{
    case Sealed = 'sealed';
    case Released = 'released';
    case Archived = 'archived';
}
