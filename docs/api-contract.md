# Contrat API Déclic — v1 initiale

Toutes les données sensibles sont déjà chiffrées côté client. Les exemples représentent des enveloppes opaques pour le serveur.

## En-têtes

```http
Content-Type: application/json
Accept: application/json
Authorization: Bearer <token opaque> # session anonyme ou jeton référent selon la route
```


## Authentification référent du prototype

Les jetons référent sont opaques et générés aléatoirement. Le serveur conserve seulement leur empreinte SHA-256, avec expiration et révocation possibles. Chaque jeton appartient à un référent rattaché à un établissement ; les dossiers des autres écoles retournent `404` afin de ne pas confirmer leur existence.

Création locale :

```sh
php artisan declic:create-referent-token <referent-id|code-établissement>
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

## GET /api/v1/schools

Annuaire public des établissements, sans donnée sensible. Le mobile l’utilise
pour découvrir automatiquement l’établissement lorsqu’un seul est configuré,
ce qui évite tout paramètre de compilation `DECLIC_SCHOOL_ID`.

```json
{
  "data": [
    { "id": "uuid", "code": "LYC-PILOTE", "name": "Lycée Pilote" }
  ]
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
  "enrollment_code": "DECLIC-1234-5678"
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

## POST /api/v1/cover-access/register

Enregistre le code court choisi par l'élève pour le camouflage agenda. Le serveur ne conserve qu'un HMAC-SHA256 du code normalisé, combiné à l'identifiant pseudonyme d'installation et à l'établissement.

```json
{
  "school_id": "uuid",
  "installation_id": "uuid",
  "access_code": "4 à 12 caractères alphanumériques"
}
```

Réponse implémentée : `201` avec `{ "data": { "registered": true } }`.

## POST /api/v1/cover-access/verify

Vérifie le même triplet sans révéler si l'installation existe :

```json
{
  "school_id": "uuid",
  "installation_id": "uuid",
  "access_code": "5317"
}
```

Réponse implémentée :

```json
{
  "data": {
    "verified": true
  }
}
```

Ces routes sont limitées en débit. Elles créent tout de même une métadonnée pseudonyme d'usage : un déploiement réel doit évaluer si cette vérification doit rester locale ou être confiée à un service séparé.

## POST /api/v1/cover-access/recovery-email

Enregistre ou retire l'adresse facultative de récupération. Le code actuel est exigé afin qu'une personne trouvant l'espace déverrouillé ne puisse pas rediriger la récupération sans connaître le PIN.

```json
{
  "school_id": "uuid",
  "installation_id": "uuid",
  "access_code": "5317",
  "recovery_email": "adresse@example.org"
}
```

`recovery_email` peut être `null` pour désactiver la récupération. Le serveur la chiffre au repos avec le cast Eloquent `encrypted`, mais peut techniquement la déchiffrer pour envoyer le message ; cette adresse reste une donnée potentiellement rattachable et doit être présentée comme un compromis.

## POST /api/v1/cover-access/recovery/request

Demande un code à 6 chiffres. La réponse est toujours `202` avec `accepted: true`, qu'une adresse existe ou non, afin de ne pas révéler la configuration.

```json
{
  "school_id": "uuid",
  "installation_id": "uuid"
}
```

Le code expire après 10 minutes, est stocké uniquement sous forme de HMAC et est invalidé après consommation. Cinq tentatives erronées le rendent inutilisable.

## POST /api/v1/cover-access/recovery/consume

Consomme le code reçu et remplace le PIN :

```json
{
  "school_id": "uuid",
  "installation_id": "uuid",
  "reset_code": "123456",
  "access_code": "nouveau-code"
}
```

Réponse implémentée : `{ "data": { "reset": true } }`. Un code incorrect, expiré ou verrouillé reçoit `410` sans distinguer publiquement la cause.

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
      "algorithm": "X25519-HKDF-SHA256-AES256GCM"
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

### Format d'enveloppe implémenté par le client Flutter

`encrypted_payload` est la représentation base64 d'un document JSON :

```json
{
  "v": 1,
  "scheme": "declic-hybrid-envelope-v1",
  "alg": "AES-256-GCM",
  "nonce": "base64",
  "ciphertext": "base64",
  "tag": "base64"
}
```

Le contenu canonique chiffré contient le récit, l'alias de la cible, le destinataire choisi, le mode, l'urgence, la date client et les métadonnées/empreintes des pièces jointes déclarées. Une clé de contenu AES-256 aléatoire est générée par signalement.

Chaque `wrapped_key` est la représentation base64 d'un document JSON :

```json
{
  "v": 1,
  "alg": "X25519-HKDF-SHA256-AES256GCM",
  "ephemeral_public_key": "base64",
  "nonce": "base64",
  "ciphertext": "base64",
  "tag": "base64"
}
```

La clé de contenu est enveloppée au moyen d'un secret éphémère X25519, dérivé par HKDF-SHA256 puis chiffré en AES-256-GCM. Le référent doit utiliser sa clé privée X25519 locale pour retrouver la clé de contenu, puis déchiffrer l'enveloppe. Cette composition doit encore recevoir un audit cryptographique indépendant avant un pilote réel.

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
