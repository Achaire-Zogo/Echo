# Gestion des clés, déchiffrement et suivi référent

Ce document distingue explicitement deux choses :

1. **l’architecture cible**, nécessaire pour un pilote réel ;
2. **l’état actuel du prototype**, qui ne doit pas être présenté comme déjà complet.

Dans Écho, il faut aussi distinguer l’**administrateur technique** du **référent de protection** :

- l’administrateur technique maintient le serveur, les référents, les clés publiques et les jetons ; il ne doit pas lire les témoignages ;
- le référent suit les dossiers dans le dashboard et sera le seul détenteur de la clé privée permettant le déchiffrement local.

## 1. Les trois secrets à ne pas confondre

| Élément | Qui le connaît ? | À quoi sert-il ? | Est-ce une clé de chiffrement ? |
| --- | --- | --- | --- |
| Code PIN de camouflage | l’élève | ouvrir l’espace sécurisé derrière l’agenda | non |
| Code d’inscription anonyme | l’élève, distribué hors ligne | créer une session anonyme de dépôt | non |
| Clé privée X25519 du référent | le référent uniquement | déchiffrer les enveloppes qui lui sont destinées | **oui** |

Les élèves ne doivent **jamais** recevoir une clé privée de référent. Ils reçoivent seulement :

- un code d’inscription anonyme distribué physiquement ;
- les **clés publiques** des référents, téléchargées par l’application depuis l’API.

## 2. Génération et distribution des clés — architecture cible

```mermaid
sequenceDiagram
    participant A as Administrateur habilité
    participant R as Appareil du référent
    participant B as Backend Laravel
    participant E as Téléphone de l'élève

    A->>R: Habilitation hors ligne du référent
    R->>R: Génère une paire X25519 localement
    Note over R: La clé privée ne quitte jamais l'appareil du référent
    R->>B: Enregistre seulement la clé publique<br/>+ version + dates de validité
    B->>B: Vérifie référent actif, établissement,<br/>rotation et révocation
    E->>B: GET /api/v1/schools/{school}/encryption-keys
    B-->>E: Liste des clés publiques actives
    A->>E: Remet séparément un code d'inscription anonyme<br/>(papier, distribution contrôlée)
```

### Règles cibles

- la paire X25519 est générée sur l’appareil du référent ou dans un outil local contrôlé ;
- la clé privée n’est jamais envoyée à Laravel ;
- Laravel publie seulement la clé publique, sa version, sa période de validité et son état de révocation ;
- une rotation produit une nouvelle `key_version` au lieu d’écraser l’historique ;
- une clé révoquée ne doit plus être utilisée pour les nouveaux signalements, mais peut rester nécessaire hors ligne pour déchiffrer d’anciennes enveloppes ;
- une version production devra signer les clés publiques et journaliser leur publication.

### État actuel du prototype

Actuellement :

- `GET /api/v1/schools/{school}/encryption-keys` distribue bien les clés publiques actives ;
- le mobile les utilise réellement pour envelopper les clés de contenu ;
- **mais les clés seedées sont des valeurs de démonstration sans clé privée exploitable** ;
- il n’existe pas encore d’endpoint ni d’interface complet de provisionnement/rotation des clés ;
- il n’existe pas encore l’outil local référent de déchiffrement.

Autrement dit : le format d’enveloppe est testé cryptographiquement côté mobile, mais les signalements seedés ne sont pas encore déchiffrables dans un workflow référent complet.

## 3. Chiffrement d’un signalement

```mermaid
flowchart TD
    subgraph T[Téléphone de l'élève]
      P[Contenu canonique JSON<br/>récit + urgence + métadonnées de pièces]
      K[Clé de contenu AES-256<br/>aléatoire et unique au signalement]
      C[Texte chiffré AES-256-GCM]
      H[Empreinte SHA-256 du contenu]
    end

    subgraph X[Enveloppe répétée pour chaque référent]
      E1[Paire X25519 éphémère]
      S1[Secret partagé X25519<br/>éphémère × clé publique référent]
      D1[Clé d'enveloppe dérivée<br/>HKDF-SHA256]
      G1[Clé de contenu chiffrée<br/>AES-256-GCM]
      W[Une clé enveloppée<br/>propre à ce référent]
      E1 --> S1 --> D1 --> G1 --> W
    end

    P --> K --> C
    P --> H
    K --> X

    C --> API[Backend aveugle]
    W --> API
    H --> API
```

### Formes exactes utilisées par le prototype mobile

```text
content_key      = aléatoire(32 octets)
content_nonce    = aléatoire(12 octets)
content_cipher   = AES-256-GCM(content_key, content_nonce, json_canonique)

shared_secret    = X25519(clé_privée_éphémère, clé_publique_référent)
wrapping_key     = HKDF-SHA256(
                     shared_secret,
                     sel = clé_publique_éphémère,
                     info = "echo-key-wrap-v1|" + recipient_key_id
                   )
wrapped_key      = AES-256-GCM(wrapping_key, nonce_aléatoire, content_key)
content_hash     = SHA-256(json_canonique)
```

L’opération d’enveloppe est répétée pour chaque clé publique de référent active. Chaque destinataire reçoit donc une `wrapped_key` différente, même si le contenu chiffré est le même.

Le backend reçoit donc :

- l’enveloppe chiffrée ;
- la ou les clés de contenu enveloppées ;
- l’empreinte d’intégrité du contenu ;
- l’empreinte de recoupement ;
- les métadonnées techniques nécessaires au coffre.

Il ne reçoit ni le texte en clair, ni la clé de contenu en clair, ni la clé privée du référent.

## 4. Déchiffrement côté référent

```mermaid
sequenceDiagram
    participant B as Backend aveugle
    participant O as Outil local référent<br/>(à implémenter)
    participant R as Clé privée du référent

    B-->>O: Enveloppe chiffrée + clé enveloppée + engagement SHA-256
    O->>O: Lit la clé publique éphémère contenue dans l'enveloppe
    O->>R: Utilise la clé privée X25519 locale
    O->>O: Recalcule le secret partagé X25519
    O->>O: Dérive la clé d'enveloppe avec HKDF-SHA256
    O->>O: Déchiffre la clé de contenu AES-256
    O->>O: Déchiffre le contenu AES-256-GCM
    O->>O: Vérifie SHA-256(contenu déchiffré)<br/>= engagement enregistré
    O-->>B: Événement de lecture/export à journaliser<br/>sans renvoyer le contenu en clair
```

### Vérifications au déchiffrement

L’outil local doit refuser l’enveloppe si :

- le tag AES-GCM de la clé enveloppée est invalide ;
- le tag AES-GCM du contenu est invalide ;
- l’identifiant de clé référent ne correspond pas à une clé connue ;
- l’empreinte SHA-256 du contenu déchiffré ne correspond pas à `content_commitment` ;
- la version de schéma n’est pas `echo-hybrid-envelope-v1`.

Le déchiffrement doit se faire dans un outil local séparé, pas dans le dashboard Laravel. Le dashboard peut afficher des métadonnées et des statuts, mais ne doit pas devenir un service de déchiffrement central.

## 5. Comment un référent suit un dossier aujourd’hui

```mermaid
flowchart TD
    CMD[php artisan echo:create-referent-token LYC-PILOTE] --> TOK[Jeton opaque affiché une seule fois]
    TOK --> LOGIN["/referent/login/"]
    LOGIN --> CHECK{Hash SHA-256 valide ?<br/>non expiré ? non révoqué ?<br/>référent actif ?}
    CHECK -- non --> REFUS[Connexion refusée]
    CHECK -- oui --> DASH[Dashboard limité à l'établissement]
    DASH --> LISTE[Liste des dossiers<br/>urgence, statut, voix, signalements]
    LISTE --> DETAIL[Détail du dossier]
    DETAIL --> META[Métadonnées visibles<br/>statut, urgence, voix indépendantes,<br/>dates, engagements, nombre de pièces]
    DETAIL --> ACTION[Changer le statut]
    ACTION --> STATES[Nouveau → En lecture → Prise en charge<br/>→ Escaladé → Clôturé]
    ACTION --> AUDIT[Journal d'audit chaîné]
    DETAIL --> READ[Consultation elle-même auditée]
    META -.->|contenu toujours chiffré| LOCAL[Outil local de déchiffrement futur]
```

### Ce que le référent peut voir dans le dashboard actuel

- dossiers ouverts après seuil ou urgence immédiate ;
- nombre de voix indépendantes ;
- niveau d’urgence déclaré ;
- statut du dossier ;
- dates de réception ;
- nombre de signalements et de pièces déclarées ;
- engagements SHA-256 tronqués ;
- nonces et identifiants techniques tronqués ;
- chronologie des statuts ;
- journal d’audit récent et validité de la chaîne.

### Ce que le référent ne voit pas

- texte des témoignages ;
- médias en clair ;
- identité supposée du signaleur ;
- clés privées ;
- signalements qui n’ont pas atteint la condition d’ouverture ;
- dossiers d’un autre établissement.

### Ouvrir le dashboard en local

```sh
cd backend
php artisan echo:create-referent-token LYC-PILOTE
php artisan serve --host=127.0.0.1 --port=8000
```

Puis ouvrir :

```text
http://127.0.0.1:8000/referent/login
```

Le jeton est affiché en clair une seule fois par la commande ; Laravel ne conserve que son empreinte SHA-256.

## 6. Point de vigilance

Le prototype permet déjà de démontrer le coffre collectif, le serveur aveugle et le suivi opérationnel. En revanche, un pilote réel exige encore :

1. un outil référent de génération et de conservation des clés privées ;
2. un outil local de déchiffrement ;
3. une procédure de rotation/révocation des clés ;
4. un audit cryptographique indépendant ;
5. une procédure humaine claire pour lire, escalader et protéger les victimes.
