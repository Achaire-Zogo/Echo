<?php

namespace App\Enums;

enum CaseStatus: string
{
    case New = 'new';
    case Reviewing = 'reviewing';
    case InProgress = 'in_progress';
    case Escalated = 'escalated';
    case Closed = 'closed';
}
