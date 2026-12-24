# Carnet

> Nom provisoire.

Application iOS personnelle pour suivre la musculation, et simplement les calories, les pas, le poids et le sommeil. Les données restent sur l'iPhone : ni compte, ni serveur, ni traceur.

**État : code de la V1 écrit, pas encore compilé dans Xcode ni essayé sur iPhone.** Voir la [feuille de route](docs/ROADMAP.md).

![Jour, muscu et séance](docs/captures/ecrans-1.png)
![Exercice suivant, bilan, progrès et réglages](docs/captures/ecrans-2.png)

Captures rendues sur Mac avec des données fictives.

## Ce que fait la V1

| Module | Contenu |
|---|---|
| **Musculation** (priorité) | Exercices, modèles de séance, séance libre ; reps, charge, échauffement, RIR optionnel ; historique, double progression, courbe de 1RM estimé |
| Nutrition | Un total de kcal par jour, protéines en option, objectif fixe |
| Pas | Lecture automatique dans l'app Santé |
| Poids | Une pesée par jour, moyenne sur 7 jours |
| Sommeil | Heures de coucher et de réveil saisies à la main |
| Accueil | Tableau du jour avec les cinq indicateurs |
| Données | Export JSON et CSV, restauration depuis le JSON |
| Rappels | Pesée du matin et export hebdomadaire, en notifications locales |

## Ce que la V1 ne fait pas

- Base d'aliments, repas détaillés, code-barres
- Synchronisation iCloud, compte utilisateur, plusieurs appareils
- App Apple Watch, widgets, Live Activity
- Supersets, calcul automatique de la prochaine charge, vidéos d'exercices
- Android

Une demande qui touche à cette liste se discute d'abord dans une issue.

## Stack

SwiftUI, Swift Charts, HealthKit (lecture des pas), base locale en JSON, iOS 17 minimum. Aucune dépendance tierce. Le détail est dans [ARCHITECTURE.md](ARCHITECTURE.md), et les raisons dans [docs/DECISIONS.md](docs/DECISIONS.md).

## Prérequis

- Mac Apple silicon sous macOS 26.6 ou plus
- Xcode 27
- Un iPhone sous iOS 17 ou plus
- Un compte Apple gratuit

## Première installation

1. Ouvrir `Carnet.xcodeproj` dans Xcode.
2. Dans la cible **Carnet**, onglet **Signing & Capabilities**, choisir son équipe personnelle.
3. Brancher l'iPhone, le sélectionner en haut de la fenêtre, puis lancer avec **⌘R**. Les tests se lancent avec **⌘U**.
4. Si l'iPhone le demande, activer le mode développeur et approuver le certificat dans Réglages > Général > VPN et gestion de l'appareil.

Si Xcode refuse l'identifiant `io.github.kouzibg.carnet`, en choisir un autre **avant** de saisir de vraies données.

## Installation hebdomadaire

Avec un compte gratuit, l'autorisation de l'app expire au bout de 7 jours. Il faut alors la réinstaller depuis Xcode.

1. Exporter ses données en JSON depuis l'app, tant qu'elle s'ouvre encore.
2. Brancher l'iPhone et relancer l'installation depuis Xcode, **par-dessus** l'app existante.
3. Ouvrir l'app et vérifier que l'historique est présent.

**Ne jamais supprimer l'app pour la réinstaller :** cela efface la base locale. Ne pas non plus changer l'identifiant de l'app (bundle ID), car iOS la traiterait comme une autre app, avec une base vide.

## Travailler sur le projet

- `main` doit toujours compiler et passer les tests. GitHub ne l'impose pas sur un repo privé gratuit : c'est une règle à respecter.
- Une branche courte par sujet : `feat/…`, `fix/…`, `docs/…`, `chore/…`.
- Une PR par branche, même seul : elle sert de relecture et d'historique.
- Commits au format [Conventional Commits](https://www.conventionalcommits.org/fr/), par exemple `feat(workout): ajoute la saisie d'une série`.
- Les tests se lancent sur le Mac avant chaque fusion. Il n'y a pas de CI pour l'instant.
- Aucun export de données personnelles dans le repo, même pour un test : utiliser des données fictives.
