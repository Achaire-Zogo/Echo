# Contrat API Écho — v1 initiale

Toutes les données sensibles sont déjà chiffrées côté client. Les exemples représentent des enveloppes opaques pour le serveur.

## En-têtes

```http
Content-Type: application/json
Accept: application/json
Authorization: Bearer <token> # uniquement pour référents ou session anonyme
```

## GET /api/v1/health

Réponse :

```json
{
  "status": "ok",
  "server_time": "2026-01-01T12:00:00Z"
}
```

## GET /api/v1/schools/{school}/encryption-keys

Réponse conceptuelle :

```json
{
  "school_id": "uuid",
  "keys": [
    {
      "recipient_type": "referent",
      "recipient_id": "uuid",
      "algorithm": "X25519",
      "public_key": "base64",
      "not_before": "date",
      "not_after": "date"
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

Réponse :

```json
{
  "anonymous_token": "token",
  "expires_at": "date"
}
```

Le serveur doit conserver seulement une empreinte du code initial et limiter les tentatives.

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
      "report_count": 3,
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
