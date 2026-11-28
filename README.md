# CodeMaster

CodeMaster est une application Flutter de démonstration pour apprendre et réviser le Code de la route. L'application est entièrement en français et utilise une base SQLite locale pour les comptes, les leçons, les questions et l'historique des réponses. La progression personnelle reste enregistrée sur l'appareil avec SharedPreferences.

> Les leçons, panneaux et questions sont des exemples fictifs. Ils ne sont pas officiels et ne remplacent pas la réglementation applicable à Madagascar. Les contenus devront être adaptés et validés avant toute utilisation pédagogique réelle.

## Démarrer

Le SDK Flutter local se trouve dans `~/Downloads/flutter`. Si la commande `flutter` n'est pas dans votre `PATH`, utilisez le chemin complet ci-dessous ou ajoutez `~/Downloads/flutter/bin` à votre `PATH`.

```sh
~/Downloads/flutter/bin/flutter pub get
~/Downloads/flutter/bin/flutter run
```

Vérification statique :

```sh
~/Downloads/flutter/bin/flutter analyze
```

## Organisation

- `lib/core/` : thème Material 3, navigation GoRouter et état Riverpod.
- `lib/data/` : modèles, thèmes, illustrations de panneaux et base SQLite locale.
- `lib/features/` : connexion, espace admin, onboarding, accueil, parcours, quiz, révision, statistiques et profil.
- `lib/shared/` : composants d'interface réutilisables.

Le premier compte créé reçoit le rôle administrateur. Depuis **Mon profil → Espace administrateur**, il est possible de créer, modifier et supprimer des leçons et leurs questions, puis de consulter les comptes et les réponses enregistrées. Les comptes et contenus restent propres à l'appareil et ne sont pas synchronisés.

Les thèmes sont disponibles dès le premier démarrage, mais la base commence sans leçons ni questions. Crée le contenu de la formation depuis l’espace administrateur ; il sera ensuite utilisé dans le parcours, les quiz et les simulations.
