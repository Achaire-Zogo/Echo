# Écho

Application mobile chiffrée de documentation et de signalement du harcèlement scolaire.

Slogan : **Parler sans être exposé. Être cru sans être seul.**

## Structure

- `mobile/` : application Flutter native, SDK épinglé avec FVM ;
- `backend/` : API Laravel servant de serveur aveugle ;
- `docs/` : dossier technique, modèle de menace, contrat API et scénario de démonstration.

## Documents principaux

- [Dossier technique complet](docs/technical-dossier.md)
- [Contrat API](docs/api-contract.md)
- [Menaces et réponses](docs/threat-model.md)
- [Scénario de démonstration](docs/demo-scenario.md)

## Principe de sécurité

Le serveur ne doit jamais recevoir de témoignage en clair. Le chiffrement est effectué côté téléphone ; Laravel orchestre les enveloppes chiffrées, le seuil collectif, le workflow référent et l'audit.

Le prototype actuel met en place les frontières, le flux et les tests. Le client Flutter utilise déjà une enveloppe hybride AES-256-GCM + X25519/HKDF, mais cette composition cryptographique n'a pas encore reçu d'audit indépendant et ne doit pas être présentée comme une protection de production.

## Démarrage mobile

```sh
fvm use 3.41.6
cd mobile
fvm flutter pub get
fvm flutter analyze
fvm flutter test
```

L'application s'ouvre toujours sur un écran d'agenda scolaire. Le bouton `+` sert à créer de vrais éléments d'agenda persistés localement. Au premier usage, l'élève configure un code court ; ensuite, saisir uniquement ce code comme titre d'un élément puis valider déclenche la vérification côté backend et ouvre l'espace sécurisé. Un titre différent est enregistré comme un élément d'agenda ordinaire, ce qui préserve le camouflage.

### URL du backend

La configuration centralisée se trouve dans `mobile/lib/core/config/api_config.dart`. Par défaut, le client API utilise `http://10.0.2.2:8000/api/v1`, valeur adaptée à un émulateur Android dont Laravel tourne sur la machine hôte.

Pour un téléphone physique en développement, utilisez de préférence la redirection USB plutôt qu'une IP locale en clair :

```sh
cd backend
php artisan serve --host=127.0.0.1 --port=8000
adb reverse tcp:8000 tcp:8000
```

puis indiquez l'URL locale et l'identifiant de l'établissement au moment du lancement Flutter :

```sh
cd mobile
fvm flutter run \
  --dart-define=ECHO_API_BASE_URL=http://127.0.0.1:8000/api/v1 \
  --dart-define=ECHO_SCHOOL_ID=<school-id>
```

Pour un émulateur Android, utilisez la valeur par défaut `http://10.0.2.2:8000/api/v1` et fournissez seulement `ECHO_SCHOOL_ID`. Remplacez `<school-id>` par l'identifiant affiché par la commande `echo:create-enrollment-code`. Le HTTP local n'est autorisé qu'en version debug vers `10.0.2.2`, `127.0.0.1` ou `localhost` ; en production, cette URL doit utiliser HTTPS.

Lors du premier passage en ligne, l'application demande le code d'inscription anonyme distribué hors ligne, l'échange contre une session opaque, récupère les clés publiques actives, puis chiffre chaque signalement en AES-256-GCM avec une clé de contenu enveloppée par X25519/HKDF avant l'envoi. Les expressions « Parler » et les documents non signalés restent locaux. Les boutons Audio, Vidéo et Image permettent maintenant d'enregistrer ou d'importer des fichiers ; ils sont copiés dans l'espace privé de l'application et leurs empreintes SHA-256/métadonnées sont incluses dans l'enveloppe chiffrée. Le transfert chiffré des blobs binaires eux-mêmes reste à implémenter.

## Démarrage backend

```sh
cd backend
composer install
php artisan migrate:fresh --seed
php artisan serve
```

Routes principales du prototype :

```text
GET  /api/v1/health
GET  /api/v1/schools/{school}/encryption-keys
POST /api/v1/enrollment/exchange
POST /api/v1/cover-access/register
POST /api/v1/cover-access/verify
POST /api/v1/reports
POST /api/v1/reports/{report}/evidence
GET  /api/v1/referent/cases
GET  /api/v1/referent/cases/{caseFile}
```

Les routes référent exigent `Authorization: Bearer <jeton>`. Seule l'empreinte SHA-256 du jeton est conservée, et chaque jeton est rattaché à un référent et à son établissement.

Pour créer un jeton local après migration :

```sh
php artisan echo:create-referent-token <referent-id|code-établissement>
```

Vous pouvez aussi définir `ECHO_REFERENT_DEMO_TOKEN` avec au moins 32 caractères avant `migrate:fresh --seed` pour générer un jeton de démonstration local.

Pour créer un code anonyme destiné à être distribué physiquement :

```sh
php artisan echo:create-enrollment-code LYC-PILOTE
```

Le mobile ou la démonstration échange ensuite ce code contre une session anonyme via `POST /api/v1/enrollment/exchange`. `ECHO_ENROLLMENT_DEMO_CODE` peut également créer un code local au seeding.


## Tableau de bord référent

Le backend inclut une interface web de vigilance pour les référents :

```text
GET  /referent/login
GET  /dashboard
GET  /dashboard/cases/{caseFile}
POST /dashboard/cases/{caseFile}/status
```

L'accès se fait en collant le jeton opaque généré par `echo:create-referent-token`. Le serveur ne conserve que son empreinte SHA-256, rattache la session à l'établissement du référent, révoque immédiatement les sessions dont le jeton devient invalide et audite chaque consultation de dossier.

Le tableau affiche :

- les dossiers actifs, nouveaux et urgents ;
- le nombre de voix indépendantes et de signalements chiffrés ;
- l'état du coffre à témoignages ;
- la chronologie des statuts ;
- les empreintes techniques tronquées ;
- l'intégrité de la chaîne globale d'audit.

Il ne déchiffre volontairement aucun témoignage : la lecture du contenu exigera un outil séparé utilisant la clé privée du référent. Les fontes Lato et EB Garamond sont auto-hébergées dans `backend/resources/fonts/` afin d'éviter une fuite de navigation vers un service externe.

Pour compiler les assets :

```sh
cd backend
npm install
npm run build
```

Pendant le développement, lancez ensuite `php artisan serve` puis ouvrez `http://127.0.0.1:8000/referent/login`.

## Vérification backend

```sh
cd backend
php artisan test --compact
vendor/bin/pint --dirty --format agent
```
