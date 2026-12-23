@props(['event'])

@php
    $label = match ($event) {
        'anonymous_session.issued' => 'Session anonyme émise',
        'encrypted_report.received' => 'Signalement chiffré reçu',
        'report_evidence.received' => 'Pièce chiffrée reçue',
        'case_file.opened' => 'Dossier ouvert',
        'case_file.viewed' => 'Dossier consulté',
        'case_status.changed' => 'Statut du dossier modifié',
        'referent_dashboard.login' => 'Connexion conseiller',
        'referent_dashboard.logout' => 'Déconnexion conseiller',
        default => str_replace(['.', '_'], ' ', $event),
    };
@endphp

{{ $label }}
