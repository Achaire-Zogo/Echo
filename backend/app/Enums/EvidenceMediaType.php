<?php

namespace App\Enums;

enum EvidenceMediaType: string
{
    case Audio = 'audio';
    case Video = 'video';
    case Image = 'image';
    case Document = 'document';
}
