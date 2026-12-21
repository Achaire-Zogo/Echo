<?php

namespace App\Enums;

enum ReferentType: string
{
    case SchoolReferent = 'school_referent';
    case NgoPartner = 'ngo_partner';
    case MinisterialLine = 'ministerial_line';
}
