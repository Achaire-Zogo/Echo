# Déclic — Dossier technique complet

## 1. Vision produit

**Déclic** est une application mobile de signalement du harcèlement scolaire conçue pour une victime mineure pouvant être surveillée, isolée ou privée de connexion stable.

Le produit ne cherche pas seulement à transmettre un message. Il doit permettre à un élève de :

1. **parler** sans être immédiatement exposé ;
2. **documenter** des incidents sans les envoyer ;
3. **signaler** lorsqu'il se sent prêt ;
4. **contribuer à un faisceau de témoignages** lorsque plusieurs élèves décrivent indépendamment les mêmes faits ou la même personne.

Slogan proposé : **Parler sans être exposé. Être cru sans être seul.**

## 2. Principes directeurs

- Le téléphone est le périmètre cryptographique principal.
- Le serveur est un **serveur aveugle** : il stocke des enveloppes chiffrées et ne doit pas pouvoir lire les témoignages.
- L'identité civile du signaleur est séparée du contenu du signalement.
- La victime choisit son niveau d'engagement et son destinataire.
- Les métadonnées sont aussi sensibles que le contenu.
- L'application reste utilisable avec un réseau intermittent.
- Aucun mécanisme de protection ne doit aggraver le risque si l'appareil est inspecté.
- Les limites de sécurité sont documentées au lieu d'être masquées.

## 3. Architecture logique

```text
┌──────────────────────────────┐
│ Application Flutter          │
│                              │
│ - interface native           │
│ - mode camouflé              │
│ - coffre local chiffré       │
│ - capture texte/audio/vidéo  │
│ - anonymisation locale       │
│ - file hors ligne            │
│ - chiffrement côté client    │
└──────────────┬───────────────┘
               │ HTTPS, enveloppes chiffrées
               ▼
┌──────────────────────────────┐
│ API Laravel                  │
│                              │
│ - distribution des clés      │
│ - jetons anonymes            │
│ - réception des enveloppes   │
│ - recoupement par empreintes │
│ - seuil du coffre            │
│ - workflow référent          │
│ - audit et rétention         │
└──────────────┬───────────────┘
               │
               ▼
┌──────────────────────────────┐
│ Référents / structure        │
│ indépendante                 │
│                              │
│ - déchiffrement local        │
│ - qualification du dossier   │
│ - prise en charge            │
│ - escalade                   │
└──────────────────────────────┘
```

## 4. Choix technologiques

### 4.1 Mobile : Flutter natif + FVM

L'interface sensible doit être écrite en widgets Flutter natifs. Une WebView ne doit pas porter le signalement, les brouillons, les preuves ou les flux cryptographiques.

Raisons :

- maîtrise insuffisante du cache et des fichiers temporaires d'une WebView ;
- surface d'attaque des ponts JavaScript ;
- comportement variable selon les versions Android ;
- difficulté à garantir le fonctionnement hors ligne ;
- risque de fuites lors de captures, d'accessibilité ou d'affichage multitâche.

Une WebView peut uniquement afficher des contenus publics : guides, informations juridiques, ressources d'aide.

FVM épingle la version Flutter dans le dépôt afin que les builds soient reproductibles.

### 4.2 Backend : Laravel API

Laravel est responsable de l'orchestration, pas de la confidentialité cryptographique :

- écoles et référents ;
- publication des clés publiques ;
- jetons d'inscription anonymes ;
- réception des enveloppes chiffrées ;
- comptage des empreintes de recoupement ;
- workflow de traitement ;
- audit ;
- notifications neutres ;
- politique de rétention.

Laravel ne reçoit ni texte en clair, ni média en clair, ni clé privée de référent.

## 5. Acteurs

| Acteur | Description | Pouvoirs à limiter |
|---|---|---|
| Élève signaleur | Victime ou témoin | Ne doit pas être identifié par défaut |
| Élève concerné | Personne signalée | Ne doit pas être publiquement accusée |
| Référent scolaire | Adulte formé | Ne consulte que les dossiers qui lui sont remis |
| Entité indépendante | ONG, ligne ministérielle, médiateur | Contre-pouvoir, pas accès illimité |
| Administrateur technique | Exploitation serveur | Ne doit pas lire les contenus |
| Attaquant local | Agresseur ou parent contrôlant le téléphone | Ne doit pas découvrir l'usage réel |
| Attaquant réseau | Interception ou observation réseau | Ne voit que du chiffré |
| Attaquant serveur | Compromission backend | Ne doit pas obtenir les contenus historiques |

## 6. Modèle de menace

| Menace | Réponse prévue | Limite assumée |
|---|---|---|
| L'agresseur prend le téléphone | camouflage, sortie rapide, verrouillage, données chiffrées | ne protège pas contre analyse forensique avancée |
| Faux signalement isolé | seuil collectif, limitation de débit, jetons anonymes | un groupe peut toujours coordonner une accusation abusive |
| Référent complice | double contrôle futur, audit, escalade indépendante | non totalement appliqué dans le MVP |
| Administrateur curieux | serveur aveugle, chiffrement enveloppe | il peut observer certaines métadonnées techniques |
| Perte du téléphone | chiffrement local, PIN, expiration des clés | la sauvegarde système doit être maîtrisée |
| Interception réseau | TLS + chiffrement applicatif | les métadonnées de connexion restent visibles |
| Réseau coupé | file locale, reprise d'envoi, compression | l'envoi peut être retardé |
| Victime identifiée par le contenu | anonymisation locale et validation humaine | la voix ou le décor peuvent toujours trahir |
| Signalement ignoré | SLA, escalade, entité indépendante | dépend de la gouvernance réelle |

## 7. Protocole cryptographique conceptuel

Le MVP simulera certaines parties, mais l'architecture cible est la suivante.

### 7.1 Clés

Chaque appareil génère :

- une paire de clés d'identité locale ;
- des clés de session ou clés uniques par signalement.

Chaque référent possède :

- une paire de clés de chiffrement ;
- une clé privée conservée hors du serveur ;
- une clé publique publiée et horodatée par l'API.

L'évolution cible peut utiliser une bibliothèque éprouvée de type libsodium :

- X25519 pour l'échange de clés ;
- Ed25519 pour les signatures ;
- AEAD pour le chiffrement authentifié ;
- SHA-256 ou équivalent pour les engagements.

### 7.2 Création d'un signalement

1. L'utilisateur crée le contenu localement.
2. Les médias sont compressés et transcodés.
3. Les métadonnées sont supprimées.
4. Une clé symétrique aléatoire est générée par signalement.
5. Le texte et les métadonnées métier sont chiffrés avec cette clé.
6. Chaque média est chiffré séparément ou par blocs.
7. Les empreintes SHA-256 sont calculées avant chiffrement.
8. La clé du signalement est enveloppée pour les destinataires autorisés.
9. L'enveloppe chiffrée est placée dans la file hors ligne.
10. Le serveur reçoit uniquement le chiffré, l'empreinte et les paramètres nécessaires.

### 7.3 Engagement d'intégrité

Chaque pièce possède :

```text
evidence_hash = SHA256(bytes_originaux_normalisés)
content_hash  = SHA256(json_canonique_du_signalement)
created_at    = horodatage client déclaratif
received_at   = horodatage serveur
```

Ces valeurs prouvent l'intégrité et l'antériorité relative. Elles ne prouvent pas que les faits allégués sont vrais.

### 7.4 Schéma opérationnel du prototype

Le document [key-management-and-decryption.md](key-management-and-decryption.md) détaille maintenant :

- la différence entre PIN de camouflage, code d'inscription anonyme et clé privée X25519 ;
- la génération cible des clés chez le référent ;
- la distribution des seules clés publiques aux applications élèves ;
- le déchiffrement local attendu hors du dashboard ;
- le parcours réel de suivi d'un dossier dans le dashboard actuel.

Point critique : les clés seedées actuellement ne possèdent pas de clé privée exploitable. Elles démontrent la distribution et l'enveloppe, mais pas encore la lecture référent complète.

## 8. Coffre à témoignages

### 8.1 Problème

Si le serveur ne peut pas lire les signalements, il ne peut pas naturellement savoir qu'ils visent la même personne.

### 8.2 Séparation nécessaire

Le système sépare :

- le contenu chiffré ;
- l'identité du signaleur ;
- l'empreinte de recoupement ;
- la clé de déchiffrement.

### 8.3 Empreinte de recoupement

Le client normalise les informations de recoupement puis produit une empreinte non réversible. Le prototype peut utiliser une combinaison de :

- établissement ;
- classe ou groupe ;
- nom normalisé de la personne signalée ;
- sel institutionnel distinct du contenu.

Limite importante : les noms sont à faible entropie. Le stockage d'une simple empreinte peut être attaqué par dictionnaire. Il faut donc une clé de recoupement ou une architecture séparée. La version production devra être revue par un spécialiste en cryptographie.

### 8.4 Déclenchement

```text
signalement 1 -> coffre verrouillé
signalement 2 -> recoupement détecté, coffre verrouillé
signalement 3 -> seuil atteint, libération contrôlée
```

Le serveur doit compter des voix indépendantes, pas seulement des lignes de signalement. La première base utilise une clé de voix pseudonyme propre au couple session/recoupement, afin qu'une même session ne puisse pas atteindre le seuil en envoyant plusieurs lignes. Cette protection ne suffit pas contre quelqu'un qui obtient plusieurs codes : la distribution physique et la limitation des codes restent nécessaires. Une version avancée devra réduire davantage la corrélation possible par le serveur.


Le seuil doit être configurable par établissement. Un seuil élevé protège contre les accusations isolées, mais peut retarder une protection nécessaire. Le canal d'urgence ne doit donc jamais dépendre exclusivement de ce seuil.

### 8.5 Double contrôle futur

La clé du dossier peut être séparée entre deux autorités :

- référent scolaire ;
- ONG, médiateur ou ligne ministérielle.

Le dossier ne devient lisible que si la gouvernance configurée est respectée. Cela réduit le risque d'un chef d'établissement complice ou d'un référent inactif.

## 9. Anonymisation locale

Avant tout envoi, l'application doit permettre :

- suppression des métadonnées EXIF et de localisation ;
- transcodage des images/vidéos ;
- floutage des visages détectés ;
- validation manuelle des zones sensibles ;
- modification de la voix ;
- suppression du modèle d'appareil et des informations réseau non nécessaires.

Avertissement produit :

> L'anonymisation réduit les éléments directement identifiants. Elle ne garantit pas l'anonymat si le contenu, la voix, l'environnement ou le récit permettent de reconnaître la personne.

## 10. Mode camouflage

Le mode camouflage est une protection contextuelle, pas une promesse d'invisibilité.

Fonctions proposées :

- nom et icône neutres ;
- écran leurre de type agenda ou révisions ;
- code discret saisi dans un formulaire d’agenda crédible ;
- sortie rapide en un geste ;
- verrouillage automatique ;
- notifications au contenu neutre ;
- suppression sélective des brouillons ;
- espace leurre en cas de contrainte.

Règles de conception :

- ne pas mentir à l'utilisateur sur le niveau de protection ;
- ne pas exposer le mode réel dans les captures ou l'écran multitâche ;
- ne pas envoyer de notification contenant les termes « harcèlement », « agresseur » ou « signalement » ;
- ne pas conserver de texte en clair dans les logs locaux.

Le prototype actuel vérifie ce code côté backend avec un identifiant pseudonyme d’installation et ne conserve qu’un HMAC. Cette métadonnée d’usage doit être traitée comme sensible ; une version de production devra réévaluer une vérification purement locale ou un service séparé.

## 11. Mode hors réseau

### 11.1 File locale

Chaque élément non envoyé possède un état :

```text
draft -> encrypting -> queued -> uploading -> uploaded -> acknowledged -> purged
```

### 11.2 Reprise

- découpage des médias en blocs ;
- reprise après interruption ;
- nouvelle tentative exponentielle ;
- vérification d'intégrité après transfert ;
- purge locale configurable après confirmation serveur.

### 11.3 SMS de secours

Le SMS ne transporte pas le signalement. Il peut seulement signaler qu'un dossier chiffré attend une synchronisation ou transmettre un code opérationnel minimal.

Exemple neutre :

```text
DECLIC-READY: 7F3A-91
```

Ce message ne doit révéler ni victime, ni cible, ni faits.

## 12. Parcours utilisateur

### Parler

- espace privé d'expression ;
- aucune transmission obligatoire ;
- ressources d'aide ;
- invitation à documenter uniquement si l'utilisateur le souhaite.

### Documenter

- journal chronologique ;
- pièces texte/audio/vidéo ;
- empreinte d'intégrité ;
- conservation locale chiffrée ;
- aucune pression à signaler immédiatement.

### Signaler

- choix du destinataire ;
- choix du niveau d'anonymat ;
- avertissement clair sur les limites ;
- contribution au coffre collectif ;
- suivi neutre du traitement.

## 13. Modèle de données Laravel

Entités principales :

| Table | Rôle |
|---|---|
| `schools` | établissements et paramètres du seuil |
| `referents` | adultes habilités |
| `referent_keys` | clés publiques et historique de rotation |
| `enrollment_tokens` | jetons anonymes à usage contrôlé |
| `encrypted_reports` | enveloppes de signalements |
| `report_evidences` | métadonnées techniques des pièces chiffrées |
| `correlation_fingerprints` | empreintes de recoupement |
| `case_files` | dossiers ouverts après seuil ou signalement direct |
| `case_status_events` | historique des décisions |
| `audit_logs` | journal d'accès et d'actions |
| `emergency_alerts` | canal de danger grave |
| `notification_tokens` | notifications neutres, minimisées |

Aucune table ne doit contenir le texte en clair du signalement.

## 14. Contrat API initial

### Clés publiques

```http
GET /api/v1/schools/{school}/encryption-keys
```

Retourne les clés publiques des destinataires configurés.

### Échange d'un jeton anonyme

```http
POST /api/v1/enrollment/exchange
```

Transforme un code distribué physiquement en capacité anonyme de synchronisation.

### Dépôt d'un signalement chiffré

```http
POST /api/v1/reports
```

Charge utile conceptuelle :

```json
{
  "school_id": "uuid",
  "client_report_id": "uuid",
  "encrypted_payload": "base64",
  "payload_nonce": "base64",
  "wrapped_keys": [],
  "correlation_fingerprint": "hex",
  "content_commitment": "hex",
  "urgency_level": "standard|serious|immediate",
  "client_created_at": "date"
}
```

### Ajout d'une pièce chiffrée

```http
POST /api/v1/reports/{report}/evidence
```

### Synchronisation hors ligne

```http
POST /api/v1/sync/batch
```

### Consultation référent

```http
GET /api/v1/referent/cases
GET /api/v1/referent/cases/{case}
POST /api/v1/referent/cases/{case}/status
```

### Danger grave

```http
POST /api/v1/emergency-alerts
```

## 15. Interface référent

Le référent doit voir :

- dossiers nouveaux ;
- seuil atteint ;
- niveau déclaré de gravité ;
- chronologie des statuts ;
- pièces disponibles après déchiffrement ;
- actions d'escalade ;
- journal de consultation.

Le référent ne doit pas voir par défaut :

- identité civile du signaleur ;
- liste brute des appareils ;
- signalements encore verrouillés ;
- contenus hors de son périmètre.

## 16. Audit

Chaque événement important doit créer une ligne d'audit :

- dépôt ;
- recoupement ;
- franchissement de seuil ;
- libération ;
- lecture ;
- changement de statut ;
- export ;
- suppression ;
- accès refusé.

Une version renforcée peut chaîner les empreintes :

```text
audit_hash[n] = SHA256(audit_hash[n-1] || canonical_event[n])
```

## 17. Gouvernance et protection de l'enfant

La technologie ne suffit pas. Le déploiement doit définir :

- qui sont les référents ;
- leur formation ;
- les délais de réponse ;
- les procédures d'escalade ;
- les cas de danger grave ;
- les règles de conservation ;
- les modalités d'information des élèves ;
- la validation juridique locale.

Le canal d'urgence doit être expliqué avant l'envoi. L'utilisateur doit savoir ce qui peut être transmis immédiatement et à qui.

## 18. Stratégie de déploiement au Cameroun

Phase pilote recommandée :

1. choisir un lycée partenaire ;
2. associer une ONG ou structure indépendante ;
3. former deux ou trois référents ;
4. distribuer des codes anonymes physiquement ;
5. limiter le pilote à quelques classes ;
6. mesurer les délais de réponse et les abandons de parcours ;
7. organiser des entretiens avec élèves et adultes ;
8. corriger avant extension.

Contraintes locales à traiter dès le départ :

- faible volume de données mobiles ;
- appareils Android anciens ;
- téléphones partagés ;
- coupures réseau ;
- méfiance envers l'administration ;
- nécessité de langues et formulations simples.

## 19. Critères de test

### Tests fonctionnels

- création d'un brouillon hors ligne ;
- chiffrement avant envoi ;
- reprise d'envoi ;
- franchissement du seuil ;
- ouverture du dossier référent ;
- mise à jour des statuts.

### Tests de sécurité

- absence de secrets dans les logs ;
- absence de contenu en clair côté serveur ;
- vérification des autorisations référent ;
- validation des tailles et types de fichiers ;
- limitation des soumissions ;
- purge des données temporaires.

### Tests utilisateurs

- sortie rapide ;
- compréhension des niveaux d'engagement ;
- compréhension de l'urgence ;
- lisibilité par des élèves ;
- comportement sur appareil Android modeste.

## 20. Découpage MVP

### Implémenté dans le prototype

- Flutter natif ;
- écrans camouflés et parcours principal ;
- création de signalement ;
- file d’attente locale en mémoire, encore non persistante ;
- synchronisation API des seuls signalements destinés au coffre ;
- enveloppe hybride AES-256-GCM avec clé de contenu enveloppée via X25519/HKDF ;
- backend Laravel API ;
- stockage d'enveloppes chiffrées ;
- empreinte de recoupement ;
- franchissement de seuil ;
- liste référent initiale.

### Partiellement démontré

- compression et import média ;
- floutage et modification vocale ;
- suppression de métadonnées ;
- SMS de secours.

### Architecture future

- double contrôle réel des clés ;
- recoupement cryptographique avancé ;
- transparence par arbre de Merkle ;
- rotation complète des clés ;
- identifiants anonymes vérifiables.

## 21. Limites à présenter honnêtement

- Le camouflage ne résiste pas nécessairement à un expert forensique.
- Le floutage et la distorsion vocale ne garantissent pas l'anonymat.
- Le hachage prouve l'intégrité, pas la véracité.
- Le seuil peut retarder un signalement isolé.
- Le système dépend de référents humains réellement formés.
- La compromission totale du téléphone peut contourner plusieurs protections.
- Les métadonnées réseau ne sont jamais totalement supprimées.

## 22. Démonstration recommandée

1. Présenter l'écran leurre.
2. Entrer discrètement dans l'espace sécurisé.
3. Créer un témoignage hors ligne.
4. Montrer l'empreinte d'intégrité.
5. Activer le réseau et synchroniser.
6. Montrer que la base serveur ne contient que du chiffré.
7. Ajouter deux témoignages indépendants.
8. Déclencher le seuil.
9. Ouvrir le dossier côté référent.
10. Montrer le journal d'audit.

## 23. Risques produits à ne pas négliger

- fausse sensation de sécurité ;
- représailles si le camouflage est découvert ;
- accusations collectives coordonnées ;
- surcharge des référents ;
- dossiers ouverts sans procédure humaine ;
- conservation excessive de données sensibles ;
- promesse juridique non validée.

## 24. Conclusion

Déclic peut se distinguer si le projet assume une architecture de **serveur aveugle**, une expérience pensée pour un téléphone contrôlé et une gouvernance indépendante. Le cœur n'est pas le chiffrement seul : c'est la transformation de témoignages isolés en signal collectif sans exposer prématurément les victimes.


## 25. État de la première base technique

### Implémenté dans le dépôt

- structure Flutter native avec écran leurre, sortie rapide, trois niveaux d'engagement, coffre local en mémoire et écran des limites ;
- version Flutter épinglée par FVM ;
- client API Flutter configuré par `DECLIC_API_BASE_URL` et `DECLIC_SCHOOL_ID` ;
- échange du code d'inscription contre une session anonyme depuis l'application ;
- chiffrement côté téléphone du contenu en AES-256-GCM et enveloppe de la clé de contenu par X25519/HKDF avant envoi ;
- API Laravel versionnée sous `/api/v1` ;
- publication des clés publiques des référents ;
- codes d'inscription anonymes hachés et sessions anonymes opaques ;
- dépôt idempotent d'enveloppes opaques ;
- pièces jointes déclarées sous forme chiffrée ;
- ouverture de dossier au seuil en comptant des voix anonymes indépendantes, ou immédiatement en cas de danger déclaré ;
- journal d'audit chaîné par empreintes ;
- accès référent par jetons opaques hachés, expirables, révocables et isolés par établissement ;
- tests Flutter et tests API Laravel.

### Non encore prêt pour un pilote réel

- audit cryptographique indépendant de la composition AES-GCM/X25519/HKDF implémentée ;
- génération réelle des paires de clés par les référents et conservation de leurs clés privées ; les clés actuellement seedées sont des valeurs de démonstration sans clé privée utilisable ;
- application ou outil référent capable de déchiffrer les enveloppes ;
- signatures et rotation contrôlée des clés publiques ;
- stockage local persistant chiffré ;
- capture et transcodage audio/vidéo ;
- floutage, distorsion vocale et suppression effective des métadonnées ;
- authentification complète des référents avec MFA et gestion de session ;
- téléversement découpé et reprise réseau ;
- SMS de secours ;
- partage de clés entre établissement et entité indépendante.

Ces éléments sont volontairement identifiés afin d'éviter qu'un prototype de démonstration soit présenté comme une protection réelle.
