<?php

namespace App\Enums;

enum ReportUrgency: string
{
    case Standard = 'standard';
    case Serious = 'serious';
    case Immediate = 'immediate';
}
