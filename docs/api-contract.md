# Contrat API Écho — v1 initiale

Toutes les données sensibles sont déjà chiffrées côté client. Les exemples représentent des enveloppes opaques pour le serveur.

## En-têtes

```http
Content-Type: application/json
Accept: application/json
Authorization: Bearer <token opaque> # uniquement pour les routes référent
```


## Authentification référent du prototype

Les jetons référent sont opaques et générés aléatoirement. Le serveur conserve seulement leur empreinte SHA-256, avec expiration et révocation possibles. Chaque jeton appartient à un référent rattaché à un établissement ; les dossiers des autres écoles retournent `404` afin de ne pas confirmer leur existence.

Création locale :

```sh
php artisan echo:create-referent-token <referent-id>
```

Cette mécanique reste une base de prototype. Un pilote réel doit ajouter MFA, gestion de session, rotation et procédures de révocation opérationnelles.

## GET /api/v1/health

Réponse :

```json
{
  "status": "ok",
  "server_time": "2026-01-01T12:00:00Z"
}
```

## GET /api/v1/schools/{school}/encryption-keys

Réponse implémentée :

```json
{
  "data": [
    {
      "recipient_key_id": "uuid",
      "recipient_type": "school_referent",
      "recipient_label": "Référent scolaire",
      "algorithm": "X25519",
      "public_key": "base64",
      "key_version": 1,
      "valid_from": "date",
      "valid_until": "date"
    }
  ]
}
```

## POST /api/v1/enrollment/exchange

```json
{
  "school_id": "uuid",
  "enrollment_code": "ECHO-1234-5678",
  "device_public_key": "base64"
}
```

Réponse implémentée :

```json
{
  "anonymous_token": "64 caractères hexadécimaux",
  "expires_at": "date"
}
```

Le serveur conserve seulement l'empreinte SHA-256 du code initial et du jeton de session. Les codes ont une expiration, une révocation et un nombre maximal d'utilisations. Le même refus `410` est utilisé pour un code invalide, expiré ou épuisé afin de limiter l'énumération. Les routes de dépôt exigent ensuite `Authorization: Bearer <anonymous_token>`.

## POST /api/v1/reports

```json
{
  "school_id": "uuid",
  "client_report_id": "uuid",
  "encrypted_payload": "base64",
  "payload_nonce": "base64",
  "wrapped_keys": [
    {
      "recipient_key_id": "uuid",
      "wrapped_key": "base64",
      "algorithm": "x25519-xsalsa20-poly1305"
    }
  ],
  "correlation_fingerprint": "hex",
  "content_commitment": "hex",
  "urgency_level": "standard",
  "client_created_at": "date"
}
```

Réponses :

- `201 Created` : enveloppe enregistrée ;
- `202 Accepted` : déjà reçue, accusé idempotent ;
- `422` : charge invalide.

## POST /api/v1/reports/{report}/evidence

```json
{
  "client_evidence_id": "uuid",
  "media_type": "audio|video|image|document",
  "encrypted_metadata": "base64",
  "ciphertext_reference": "storage-key",
  "evidence_commitment": "hex",
  "size_bytes": 123456,
  "chunk_count": 4
}
```

Le prototype stocke les objets chiffrés comme données opaques.

## POST /api/v1/sync/batch

Permet d'envoyer plusieurs opérations créées hors ligne. Chaque opération doit être idempotente grâce à un identifiant client stable.

## GET /api/v1/referent/cases

Réponse :

```json
{
  "data": [
    {
      "id": "uuid",
      "status": "new|reviewing|in_progress|escalated|closed",
      "urgency_level": "standard|serious|immediate",
      "voice_count": 3,
      "threshold_reached_at": "date",
      "created_at": "date"
    }
  ]
}
```

## POST /api/v1/referent/cases/{case}/status

```json
{
  "status": "reviewing",
  "note_ciphertext": "base64"
}
```

Les notes internes sensibles peuvent également être chiffrées selon les destinataires.

## POST /api/v1/emergency-alerts

```json
{
  "school_id": "uuid",
  "encrypted_payload": "base64",
  "content_commitment": "hex",
  "client_created_at": "date"
}
```

Le traitement immédiat relève de la gouvernance et non seulement de l'API.


## État d'implémentation du contrat

Implémenté : santé, clés publiques, échange de code anonyme, dépôt de signalement, pièce chiffrée, liste, détail et changement de statut référent.

Encore conceptuel : synchronisation par lot, alerte SMS, révocation distribuée et partage de clés à double contrôle.


Le comptage du seuil retient une seule voix par session anonyme pour une même empreinte de recoupement.
