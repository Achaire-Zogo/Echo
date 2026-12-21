# Écho — notes pour agents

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
php artisan migrate:fresh --seed
```

## Contraintes importantes

- Flutter est épinglé avec FVM à la version 3.41.6.
- L'interface sensible doit rester en Flutter natif, pas en WebView.
- Le backend Laravel est un serveur aveugle : ne pas ajouter de traitement qui exige du texte ou des médias en clair.
- Le chiffrement actuel côté mobile est explicitement un prototype opaque en base64 ; ne pas le présenter comme du chiffrement réel.
- Les routes référent doivent conserver l'isolation par établissement.
- Le seuil collectif doit compter des voix indépendantes, pas seulement des lignes de signalement.
