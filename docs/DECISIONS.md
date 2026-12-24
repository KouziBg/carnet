# Décisions

Une décision par section. Pour en changer, ajouter une nouvelle entrée qui remplace l'ancienne, sans effacer celle-ci.

Toutes les décisions ci-dessous datent du 24 décembre 2026.

## 001. SwiftUI natif plutôt qu'Expo

- **Contexte :** iOS seulement, développeur à l'aise en React mais pas en Swift.
- **Décision :** SwiftUI.
- **Contrepartie :** progression plus lente au début et relecture du code plus difficile.
- **À revoir si :** Android devient un besoin réel.

## 002. SwiftData plutôt que SQLite (GRDB)

**Remplacée par la décision 009.**

- **Contexte :** un seul utilisateur, quelques milliers de séries par an, des relations simples.
- **Décision :** SwiftData, avec iOS 18 minimum pour les contraintes d'unicité sur plusieurs champs.
- **Contrepartie :** moins de contrôle qu'en SQL sur les agrégats et les migrations.
- **À revoir si :** l'affichage de l'historique devient lent ou si une migration n'est pas exprimable.

## 003. Aucune synchronisation ni compte

- **Contexte :** l'objectif premier est de garder le contrôle. La règle 5.1.3(ii) d'Apple restreint le stockage de données de santé dans iCloud.
- **Décision :** base locale, export et restauration manuels.
- **Contrepartie :** sans export ni sauvegarde de l'iPhone, les données peuvent être perdues.
- **À revoir si :** un second appareil devient nécessaire. Les contraintes d'unicité ne sont pas compatibles avec la synchronisation CloudKit de SwiftData.

## 004. Compte Apple gratuit

- **Contexte :** aucune dépense souhaitée.
- **Décision :** installation depuis Xcode, à refaire tous les 7 jours. HealthKit reste disponible.
- **Contrepartie :** ni TestFlight, ni App Store, ni notifications push. Les rappels passent par des notifications locales.
- **À revoir si :** l'app a prouvé son utilité, ou si la réinstallation hebdomadaire devient pénible.

## 005. Nutrition en total quotidien

- **Contexte :** la musculation est prioritaire, et une base d'aliments coûte cher à intégrer.
- **Décision :** une valeur par nutriment et par jour.
- **Contrepartie :** en cas de passage aux repas détaillés, les anciens jours resteront de simples totaux.

## 006. Double progression comme règle principale

- **Contexte :** il faut une règle claire, lisible en séance.
- **Décision :** fourchette de reps par exercice et signal de palier. Le 1RM estimé n'est qu'une courbe de tendance.
- **Contrepartie :** peu adapté aux programmes en pourcentage du 1RM.

## 007. HealthKit limité à la lecture des pas

- **Contexte :** iPhone seul, sans montre ni balance connectée.
- **Décision :** poids et sommeil saisis dans l'app, rien n'est écrit dans Santé.
- **Contrepartie :** ces données ne sont pas visibles dans les autres apps de santé.
- **À revoir si :** une montre ou une balance connectée arrive.

## 008. Repo privé, sans CI

- **Contexte :** aucune dépense souhaitée ; les minutes macOS de GitHub Actions sont limitées sur un repo privé.
- **Décision :** tests lancés sur le Mac avant chaque fusion, `main` protégée par convention.
- **Contrepartie :** rien n'empêche techniquement de pousser un code cassé.

## 009. Un fichier JSON local plutôt que SwiftData

- **Contexte :** le Mac de développement n'a pas encore Xcode, donc SwiftData ne peut ni y être compilé ni y être testé. Un seul utilisateur produit environ 1 Mo de données par an.
- **Décision :** toute la base est un fichier JSON écrit de façon atomique, au même format que l'export.
- **Avantages :** enregistrement, reprise après incident et restauration réellement testés ; un seul format à faire évoluer ; données lisibles sans l'app.
- **Contrepartie :** le fichier entier est réécrit à chaque changement, et tout est chargé en mémoire.
- **À revoir si :** l'enregistrement devient perceptible, sans doute au-delà de 10 Mo. Seul `Store` serait à changer.

## 010. iOS 17 minimum

- **Contexte :** iOS 18 n'était requis que par SwiftData, et le modèle d'iPhone n'est pas connu.
- **Décision :** iOS 17, première version avec toutes les animations et vibrations utilisées.

## 011. Un style ludique assumé

- **Contexte :** les premières maquettes étaient trop sages.
- **Décision :** gros contours, une couleur franche par onglet, boutons qui s'enfoncent, disques colorés qui suivent la charge, et Fonte, une kettlebell qui réagit à la journée.
- **Contrepartie :** pas de thème sombre en V1, et davantage de composants dessinés à la main.
- **Limite :** les animations se coupent avec le réglage « Réduire les animations » d'iOS, sauf l'enfoncement des boutons et les transitions courtes.
