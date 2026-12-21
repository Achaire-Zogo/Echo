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
