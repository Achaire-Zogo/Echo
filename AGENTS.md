# Déclic — notes pour agents

## Commandes de vérification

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
php artisan migrate:fresh --seed
```

## Contraintes importantes

- Flutter est épinglé avec FVM à la version 3.41.6.
- L'interface sensible doit rester en Flutter natif, pas en WebView.
- Le backend Laravel est un serveur aveugle : ne pas ajouter de traitement qui exige du texte ou des médias en clair.
- Le mobile utilise une enveloppe hybride AES-256-GCM + X25519/HKDF non auditée ; ne pas la présenter comme une protection de production tant qu'elle n'a pas reçu d'audit cryptographique indépendant.
- La vérification backend du code de camouflage crée une métadonnée pseudonyme sensible ; ne pas la relier aux signalements ni aux sessions anonymes.
- Les routes référent doivent conserver l'isolation par établissement.
- Le seuil collectif doit compter des voix indépendantes, pas seulement des lignes de signalement.
