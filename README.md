<p align="center">
  <img src="mobile/assets/logo/declic_logo.png" alt="Logo Déclic" width="128" />
</p>

<h1 align="center">Déclic</h1>

<p align="center">
  <strong>Parler sans être exposé. Être cru sans être seul.</strong><br/>
  Application mobile camouflée et backend aveugle pour documenter puis signaler le harcèlement scolaire.
</p>

---

## Pourquoi Déclic ?

Dans beaucoup de situations de harcèlement, la victime ne manque pas seulement d’un formulaire : elle craint les représailles, le téléphone peut être inspecté, le réseau est instable et l’autorité locale n’est pas toujours perçue comme neutre.

Déclic répond à ces contraintes avec trois idées complémentaires :

1. **Camouflage crédible** — l’application s’ouvre comme un agenda scolaire utilisable, pas comme un faux écran décoratif.
2. **Serveur aveugle** — les témoignages sont chiffrés sur le téléphone avant l’envoi ; Laravel ne lit pas les récits.
3. **Voix collectives** — plusieurs signalements indépendants visant une même situation peuvent atteindre un seuil et déclencher l’examen sans exiger qu’une victime se dévoile immédiatement.

> Déclic est un prototype technique sérieux, pas encore un produit prêt pour un déploiement réel auprès de mineurs. Les limites sont explicitement listées plus bas.

## Aperçu visuel

<table>
  <tr>
    <td align="center"><img src="docs/screenshots/agenda-empty.jpg" width="210" alt="Agenda vide"/><br/><sub>Agenda vide au premier lancement</sub></td>
    <td align="center"><img src="docs/screenshots/agenda-cover.jpg" width="210" alt="Agenda rempli"/><br/><sub>Exemple après remplissage par l’élève</sub></td>
    <td align="center"><img src="docs/screenshots/agenda-form.jpg" width="210" alt="Formulaire agenda"/><br/><sub>Ajout crédible d’un élément</sub></td>
  </tr>
  <tr>
    <td align="center"><img src="docs/screenshots/secure-home.jpg" width="210" alt="Espace sécurisé"/><br/><sub>Espace sécurisé</sub></td>
    <td align="center"><img src="docs/screenshots/security-settings.jpg" width="210" alt="Réglages code et récupération"/><br/><sub>Changement de PIN et récupération</sub></td>
    <td></td>
  </tr>
</table>

La version actuelle ajoute aussi :

- un **splash screen animé** au lancement ;
- un agenda **initialement vide**, rempli uniquement par l’utilisateur ;
- un changement de code PIN depuis l’espace sécurisé ;
- une adresse e-mail facultative de récupération avec code de réinitialisation ;
- la capture ou l’import audio, vidéo et image dans le compositeur de témoignage.

## Parcours utilisateur

### Camouflage et accès sécurisé

```mermaid
flowchart LR
    A[Ouverture de l'application] --> B[Splash animé]
    B --> C[Agenda vide ou rempli par l'élève]
    C -->|Bouton +| D[Formulaire ordinaire]
    D -->|Titre normal| E[Élément d'agenda enregistré]
    D -->|Titre = code PIN| F[Vérification backend]
    F -->|Code reconnu| G[Espace sécurisé Déclic]
    F -->|Code refusé| H[Comportement discret / agenda]
```

Le point important est que le formulaire d’agenda n’est pas une simple couverture visuelle : il fonctionne réellement. L’élève peut ajouter, cocher et supprimer ses cours, devoirs et rappels.

### Trois niveaux dans l’espace sécurisé

| Niveau | Usage | Envoi réseau |
| --- | --- | --- |
| **Parler** | écrire librement, sans engagement | non |
| **Documenter** | conserver des éléments datés et leurs empreintes | non, sauf décision ultérieure |
| **Signaler** | créer une enveloppe chiffrée destinée au référent choisi | oui, après synchronisation |

### Coffre à témoignages

```mermaid
sequenceDiagram
    participant A as Victime A
    participant B as Victime B
    participant C as Victime C
    participant S as Serveur aveugle
    participant R as Référent

    A->>S: Enveloppe chiffrée + empreinte de recoupement
    B->>S: Enveloppe chiffrée + même empreinte
    C->>S: Enveloppe chiffrée + même empreinte
    S->>S: Compte les voix indépendantes
    S->>R: Seuil atteint / dossier à examiner
    R->>S: Consultation auditée
```

Le serveur compte des empreintes et des voix indépendantes, mais ne déchiffre pas les témoignages. La lecture finale exige la clé privée du destinataire.

## Architecture

```mermaid
flowchart TB
    subgraph T[Téléphone — zone sensible]
      UI[Flutter natif]
      AG[Agenda camouflé persistant]
      MED[Capture/import médias]
      VAULT[Brouillons et coffre local]
      CRYPTO[Chiffrement AES-256-GCM<br/>+ enveloppe X25519/HKDF]
    end

    subgraph B[Backend Laravel — serveur aveugle]
      API[API v1]
      DB[(Enveloppes chiffrées)]
      FP[Empreintes de recoupement]
      AUDIT[Journal d'audit chaîné]
      MAIL[Codes de récupération]
    end

    subgraph R[Référent]
      DASH[Dashboard Blade]
      KEY[Clé privée locale — outil futur]
    end

    UI --> AG
    UI --> VAULT
    MED --> VAULT
    VAULT --> CRYPTO
    CRYPTO --> API
    API --> DB
    API --> FP
    API --> AUDIT
    API --> MAIL
    DASH --> API
    KEY -. déchiffrement futur .-> DB
```

### Règle de sécurité centrale

Le texte d’un témoignage, les médias et les détails identifiants ne doivent jamais être nécessaires en clair côté Laravel. Le backend orchestre :

- sessions anonymes ;
- enveloppes chiffrées ;
- seuils et dossiers ;
- audit ;
- statuts opérationnels ;
- récupération du code de camouflage.

Il ne devient pas un lecteur omniscient.

## Clés, déchiffrement et suivi d’un dossier

### Qui reçoit quoi ?

Les élèves ne reçoivent **jamais** de clé privée. Trois éléments distincts doivent être séparés :

| Élément | Détenu par | Rôle |
| --- | --- | --- |
| PIN de camouflage | l’élève | ouvrir l’espace sécurisé derrière l’agenda |
| Code d’inscription anonyme | l’élève, distribué hors ligne | créer une session anonyme de dépôt |
| Clé privée X25519 | le référent uniquement | déchiffrer les signalements qui lui sont destinés |

```mermaid
sequenceDiagram
    participant A as Administrateur habilité
    participant R as Appareil du référent
    participant B as Backend Laravel
    participant E as Téléphone de l'élève

    A->>R: Habilitation hors ligne
    R->>R: Génère la paire X25519 localement
    Note over R: La clé privée ne quitte pas l'appareil
    R->>B: Enregistre seulement la clé publique
    E->>B: Télécharge les clés publiques actives
    B-->>E: Clés publiques X25519 + version + validité
    A->>E: Distribue séparément le code anonyme<br/>par un canal physique contrôlé
```

Dans le prototype actuel, `php artisan declic:create-referent-key LYC-PILOTE` génère une vraie paire X25519 : la clé publique est enregistrée, la clé privée affichée une seule fois puis oubliée du serveur. Le mobile chiffre automatiquement pour toutes les clés publiques actives. Limite connue : la paire est générée sur le serveur — un pilote réel devra la générer sur l’appareil du référent.

### Comment le déchiffrement doit se passer

```mermaid
sequenceDiagram
    participant B as Backend aveugle
    participant O as Navigateur du conseiller d'orientation
    participant K as Clé privée X25519 locale

    B-->>O: Enveloppe chiffrée + clé de contenu enveloppée
    O->>O: Lit la clé publique éphémère de l’enveloppe
    O->>K: Utilise la clé privée du référent
    O->>O: Recalcule le secret X25519
    O->>O: Dérive la clé d’enveloppe avec HKDF-SHA256
    O->>O: Déchiffre la clé de contenu AES-256
    O->>O: Déchiffre le témoignage AES-256-GCM
    O->>O: Vérifie l’engagement SHA-256 du contenu
```

Le déchiffrement est réalisé **dans le navigateur du conseiller d’orientation**, en JavaScript local : la clé privée est collée dans la page du dossier, utilisée en mémoire puis effacée — jamais transmise ni stockée. Le serveur ne déchiffre rien : il livre seulement l’enveloppe illisible. L’intégrité SHA-256 de chaque témoignage est revérifiée automatiquement avant affichage. Ce mécanisme est validé de bout en bout contre le code de chiffrement mobile de production.

### Comment un référent suit un dossier

```mermaid
flowchart TD
    T[Jeton référent opaque<br/>créé par commande artisan] --> L["/referent/login/"]
    L --> V{Jeton valide, actif,<br/>non expiré et non révoqué ?}
    V -- non --> X[Connexion refusée]
    V -- oui --> D[Dashboard isolé par établissement]
    D --> C[Liste des dossiers ouverts<br/>par seuil ou urgence immédiate]
    C --> S[Détail : statut, urgence, voix indépendantes,<br/>dates et pièces jointes déclarées]
    S --> K[Clé personnelle collée<br/>dans le navigateur]
    K --> DE[Témoignage lu localement<br/>intégrité revérifiée]
    S --> U[Mise à jour du statut]
    U --> N[Nouveau → En lecture → Prise en charge<br/>→ Escaladé → Clôturé]
    S --> J[Consultation auditée]
    U --> J
    J --> A[Chaîne d’audit SHA-256 vérifiable]
```

Le conseiller d’orientation suit l’état opérationnel du dossier et lit les témoignages localement dans son navigateur ; le serveur ne voit jamais ni la clé privée ni le contenu. L’interface n’affiche volontairement aucun détail technique de chiffrement (empreintes, nonces, enveloppes) : seules les informations utiles à la protection des élèves sont mises en avant. L’administrateur technique maintient les accès et les clés publiques sans devenir lecteur des témoignages. Le détail complet est documenté dans [docs/key-management-and-decryption.md](docs/key-management-and-decryption.md).

## Fonctionnalités du prototype

### Mobile Flutter

- splash screen animé avec le logo Déclic ;
- application visible sous le nom **Agenda scolaire** ;
- icône de lanceur neutre, différente du logo interne ;
- agenda vide au départ puis réellement utilisable ;
- ajout, validation et suppression d’éléments ;
- code PIN configuré au premier usage ;
- ouverture sécurisée en saisissant uniquement le PIN comme titre d’un nouvel élément ;
- sortie rapide vers l’agenda ;
- trois niveaux : Parler, Documenter, Signaler ;
- centre de conseils adapté à la situation (danger immédiat, chantage d'un adulte, cyberharcèlement, exclusion, témoin, téléphone contrôlé) avec les numéros d'urgence et la marche à suivre après un signalement ;
- capture/import audio, vidéo et image ;
- calcul d’empreintes SHA-256 des pièces jointes ;
- changement de PIN ;
- adresse e-mail facultative de récupération ;
- réinitialisation du PIN par code à 6 chiffres ;
- file hors ligne et synchronisation explicite ;
- chiffrement hybride avant envoi ;
- HTTP public interdit hors configuration de développement local.

### Backend Laravel

- API versionnée `/api/v1` ;
- codes d’inscription anonymes hachés ;
- sessions anonymes opaques ;
- clés publiques des référents ;
- dépôt idempotent de signalements chiffrés ;
- seuil par voix indépendantes ;
- dossiers isolés par établissement ;
- jetons référents hachés, expirables et révocables ;
- journal d’audit chaîné ;
- dashboard référent Blade/Tailwind ;
- enregistrement et vérification du PIN de camouflage par HMAC ;
- adresse e-mail de récupération chiffrée au repos ;
- envoi de code de réinitialisation expirant après 10 minutes.

## Flux de récupération du PIN

```mermaid
sequenceDiagram
    participant U as Élève
    participant M as Mobile
    participant L as Laravel
    participant E as Adresse e-mail

    U->>M: Enregistre une adresse depuis l'espace sécurisé
    M->>L: Adresse transmise pour stockage chiffré
    U->>M: Code oublié → demande de réinitialisation
    M->>L: Demande avec identifiant pseudonyme d'installation
    L->>E: Code à 6 chiffres, valide 10 minutes
    U->>M: Code reçu + nouveau PIN
    M->>L: Vérification HMAC du code
    L-->>M: PIN remplacé si le code est valide
```

### Compromis de confidentialité

L’adresse e-mail de récupération est **facultative** et doit être présentée comme un compromis : elle facilite la récupération, mais crée une donnée potentiellement rattachable à une personne. Dans ce prototype, elle est chiffrée au repos, mais le serveur peut techniquement la déchiffrer pour envoyer le message. Un déploiement réel devra évaluer des alternatives : service de messagerie séparé, récupération physiquement assistée par un référent, ou code de secours hors ligne.

## Structure du dépôt

```text
Declic/
├── mobile/                 # Application Flutter native
│   ├── assets/logo/        # Logo Déclic
│   └── lib/
│       ├── core/           # API, chiffrement, modèles, médias
│       └── features/       # agenda, espace sécurisé, signalement, réglages
├── backend/                # API Laravel + dashboard référent
├── docs/
│   ├── screenshots/        # captures utilisées dans ce README
│   ├── technical-dossier.md
│   ├── threat-model.md
│   ├── api-contract.md
│   └── demo-scenario.md
└── scripts/
```

## Démarrage rapide

### 1. Backend

```sh
cd backend
composer install
php artisan migrate:fresh --seed
php artisan serve --host=127.0.0.1 --port=8000
```

Créer un code d’inscription anonyme :

```sh
php artisan declic:create-enrollment-code LYC-PILOTE --uses=5
```

Créer un jeton référent :

```sh
php artisan declic:create-referent-key LYC-PILOTE --revoke-others
php artisan declic:create-referent-token LYC-PILOTE
```

La première commande affiche la **clé privée du conseiller d’orientation** une seule fois : elle sert à lire les témoignages dans le navigateur et n’est pas conservée par le serveur. La seconde crée le jeton de connexion au tableau de vigilance, disponible sur :

```text
http://127.0.0.1:8000/referent/login
```

### 2. Mobile sur téléphone physique

```sh
adb reverse tcp:8000 tcp:8000

cd mobile
fvm flutter run \
  --dart-define=DECLIC_API_BASE_URL=http://127.0.0.1:8000/api/v1
```

L’établissement est découvert automatiquement : le mobile interroge `GET /api/v1/schools` et adopte l’unique établissement actif. `--dart-define=DECLIC_SCHOOL_ID=<uuid>` ne reste nécessaire que si le serveur héberge **plusieurs** établissements.

### 3. Mobile sur émulateur Android

```sh
cd mobile
fvm flutter run
```

L’émulateur utilise par défaut :

```text
http://10.0.2.2:8000/api/v1
```

## Vérification

Mobile :

```sh
cd mobile
fvm flutter analyze
fvm flutter test
fvm flutter build apk --debug
```

Backend :

```sh
cd backend
php artisan test --compact
vendor/bin/pint --dirty --format agent
npm run build
```

## API principale

```text
GET  /api/v1/health
GET  /api/v1/schools                         (annuaire public des établissements)
GET  /api/v1/schools/{school}/encryption-keys
POST /api/v1/enrollment/exchange

POST /api/v1/cover-access/register
POST /api/v1/cover-access/verify
POST /api/v1/cover-access/recovery-email
POST /api/v1/cover-access/recovery/request
POST /api/v1/cover-access/recovery/consume

POST /api/v1/reports
POST /api/v1/reports/{report}/evidence

GET  /api/v1/referent/cases
GET  /api/v1/referent/cases/{caseFile}
POST /api/v1/referent/cases/{caseFile}/status
```

Le contrat détaillé est dans [docs/api-contract.md](docs/api-contract.md).

## Ce qui reste à faire avant un pilote réel

Priorité haute :

1. audit cryptographique indépendant de l’enveloppe hybride ;
2. outil local de déchiffrement référent avec clé privée X25519 ;
3. chiffrement et transfert réel des blobs médias, pas seulement de leurs métadonnées ;
4. stockage local chiffré des brouillons et pièces jointes ;
5. mécanisme de recoupement plus résistant aux attaques par dictionnaire ;
6. procédure opérationnelle avec professionnels de protection de l’enfance ;
7. analyse juridique camerounaise complète ;
8. gestion des abus, collusions et faux signalements ;
9. suppression contrôlée des métadonnées serveur ;
10. test terrain avec réseau faible et appareils Android anciens.

## Documents complémentaires

- [Dossier technique complet](docs/technical-dossier.md)
- [Modèle de menace](docs/threat-model.md)
- [Contrat API](docs/api-contract.md)
- [Gestion des clés, déchiffrement et suivi référent](docs/key-management-and-decryption.md)
- [Scénario de démonstration](docs/demo-scenario.md)

## Positionnement honnête

Déclic ne promet pas l’invisibilité absolue. Le camouflage réduit le risque d’une inspection superficielle, le chiffrement réduit l’exposition du contenu, et le coffre collectif réduit la solitude de la victime. Aucun de ces mécanismes ne supprime le risque humain, juridique ou technique. C’est précisément pour cela que les limites sont documentées dans le dépôt.




