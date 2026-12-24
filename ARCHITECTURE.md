# Architecture

Ce document décrit la V1. Les raisons des choix sont dans [docs/DECISIONS.md](docs/DECISIONS.md).

## Principes

1. **Tout en local.** L'app fonctionne sans réseau et n'envoie rien.
2. **La saisie d'une série passe avant tout.** Cible : 5 secondes, à une main.
3. **L'historique ne change pas tout seul.** Modifier un exercice ne réécrit pas les séances passées.
4. **Les calculs sont isolés.** Ils se testent sans interface ni base de données.
5. **Pas de dépendance tierce** sans décision écrite.

## Vue d'ensemble

```
Interface (SwiftUI)
   │
   ├── lit et écrit ──► Données (Store) ──────► journal.json
   │
   ├── appelle ───────► Domaine (calculs purs)
   │
   └── appelle ───────► Services : HealthKit, notifications, export
```

| Couche | Rôle | Règle |
|---|---|---|
| Interface | Un dossier par fonctionnalité | Lit le `Store` ; aucun calcul métier dans une vue |
| Domaine | Modèles, progression, 1RM, moyennes, règles de date | N'importe que Foundation |
| Données | Enregistrement, contrôle, export, catalogue | `Store` est le seul point d'écriture |
| Services | Accès à HealthKit et aux notifications | Aucune donnée conservée |

Pas de framework d'architecture (TCA, VIPER) : le projet n'en a pas besoin.

## Sources de vérité

| Donnée | Source de vérité | Dans notre base ? |
|---|---|---|
| Séances, exercices, modèles | Base locale | Oui |
| Calories, protéines, objectifs | Base locale | Oui |
| Poids, sommeil | Base locale (saisie manuelle) | Oui |
| Pas | HealthKit | Non, relus à chaque affichage |

L'app n'écrit rien dans Santé en V1.

## Modèle de données

### Conventions

- **Masses en grammes, en nombres entiers.** 2,5 kg devient 2500. Les comparaisons de charges sont exactes.
- **Jour (`dayKey`) au format `AAAA-MM-JJ`**, calculé avec le fuseau horaire au moment de la saisie. Voyager ne déplace pas une pesée passée.
- **Identifiants UUID**, stables entre export et restauration.
- **Valeurs calculées non stockées :** 1RM, volume, durée de sommeil, moyennes.

### Musculation

| Entité | Champs principaux |
|---|---|
| `Exercise` | nom, groupe musculaire, type de charge, unilatéral, `repMin`, `repMax`, incrément (g), clé du catalogue si fourni, archivé |
| `WorkoutTemplate` | nom, liste ordonnée d'exercices |
| `TemplateItem` | exercice, nombre de séries prévu |
| `WorkoutSession` | début, fin, `dayKey`, nom du modèle copié, note, liste ordonnée d'exercices |
| `SessionExercise` | exercice, copie de `repMin`, `repMax`, incrément et séries prévues |
| `SetEntry` | reps, charge (g), échauffement, RIR optionnel, heure |

```
WorkoutTemplate 1 ── n TemplateItem     n ── 1 Exercise
WorkoutSession  1 ── n SessionExercise  n ── 1 Exercise
SessionExercise 1 ── n SetEntry
```

**Sens de la charge selon le type :**

| Type | Charge enregistrée |
|---|---|
| Barre, machine, poulie | Charge totale, barre comprise |
| Haltères | Charge d'**un** haltère |
| Poids du corps | Lest ajouté ; 0 sans lest, négatif en cas d'assistance |

**Exercice unilatéral :** une ligne par série, avec les reps du côté le plus faible. Séparer gauche et droite doublerait la saisie.

**Suppression :** un exercice déjà utilisé s'archive et ne se supprime pas. Supprimer une séance supprime ses séries. Supprimer un modèle ne touche pas aux séances passées.

### Suivi quotidien

| Entité | Champs principaux | Unicité |
|---|---|---|
| `NutrientTotal` | `dayKey`, code du nutriment, quantité | jour + nutriment |
| `NutrientTarget` | code du nutriment, objectif | nutriment |
| `WeightEntry` | `dayKey`, masse (g), heure | jour |
| `SleepEntry` | `dayKey` du réveil, coucher, réveil | jour |

Les nutriments sont des lignes et non des colonnes : `energy_kcal` et `protein_g` en V1, puis `potassium_mg` ou d'autres sans migration.

`SleepEntry` mesure le temps entre coucher et réveil, pas le temps réellement endormi. L'interface doit le dire. Les siestes sont exclues.

## Règles de calcul

### Double progression

Le palier est atteint quand, dans la dernière séance terminée de l'exercice, toutes ces conditions sont vraies :

- les séries de travail (hors échauffement) sont toutes à la même charge ;
- chacune atteint au moins `repMax` ;
- leur nombre est au moins égal au nombre prévu, s'il y en a un.

Une séance libre n'a pas de nombre de séries prévu : l'app n'y annonce pas de palier.

L'app affiche alors « Palier atteint » et rappelle l'incrément réglé pour l'exercice. Elle ne calcule ni ne remplit la charge suivante. Le message réapparaît au début de la séance suivante.

### 1RM estimé

- Formule d'Epley : charge × (1 + reps ÷ 30). Pour 1 rep, la charge elle-même.
- Séries de travail de 1 à 10 reps seulement.
- La courbe retient la meilleure valeur de chaque séance.
- Pas de courbe pour les exercices au poids du corps : elle dépendrait du poids du jour.

### Poids

Moyenne des pesées disponibles sur les 7 derniers jours calendaires. Rien n'est affiché en dessous de 3 pesées.

## HealthKit

- Une seule autorisation : la lecture des pas, demandée quand l'utilisateur active ce module.
- Total du jour obtenu par une requête statistique cumulée, qui gère les doublons entre sources.
- **iOS n'indique pas si la lecture a été refusée.** Sans donnée, l'app affiche « Aucun pas disponible » avec le chemin vers les réglages, sans affirmer qu'il y a eu refus.
- Pas de lecture en arrière-plan en V1.

## Export et restauration

- **JSON :** copie complète de la base, avec version du format et date. C'est le seul format restaurable.
- **CSV :** un fichier par domaine, pour un tableur.
- Les pas ne sont pas exportés, car ils restent dans Santé.
- **La restauration remplace tout.** Ordre : valider le fichier entier, demander confirmation en proposant un export de l'état actuel, puis écrire en une seule opération. En cas d'erreur, la base reste intacte.
- Le JSON n'est pas chiffré : l'app le rappelle à côté du bouton.

La base est aussi incluse par défaut dans la sauvegarde de l'iPhone, si l'utilisateur l'a activée.

## Enregistrement

- Toute la base tient dans un fichier, `journal.json`, au même format que l'export.
- Chaque changement est écrit aussitôt, en arrière-plan. L'écriture est atomique : une coupure laisse l'ancien fichier intact.
- Avant la première écriture du jour, l'état précédent est copié dans `journal.veille.json`.
- **Fichier abîmé :** il est mis de côté, la copie de la veille prend le relais et l'app le dit.
- **Fichier d'une version plus récente, ou rien de lisible :** l'app s'arrête sur un écran qui propose de restaurer. Elle n'écrase rien.

## Évolution du format

- Le champ `format` donne la version, 1 pour l'instant.
- Une fois de vraies données enregistrées, tout changement incompatible crée une version suivante, avec une mise à niveau dans `JournalCoding.decode` et un test qui part d'un fichier de l'ancienne version.
- Un ancien export doit rester restaurable.

## Tests

| Niveau | Cible |
|---|---|
| Unitaires | Tout le domaine : paliers, 1RM, moyennes, dates, changements d'heure et de fuseau |
| Intégration | Fichier abîmé ou trop récent, unicité, aller-retour export puis restauration, logique de saisie d'une séance |
| Manuel, sur iPhone | HealthKit, notifications, réinstallation par-dessus |

## Structure du repo

```
Carnet.xcodeproj
Carnet/
  App/            démarrage, onglets, écran de secours
  Features/       Today, Workout, Progress, Settings
  Domain/         modèles et calculs purs
  Data/           Store, fichier, contrôle, CSV, catalogue
  Services/       HealthKit, notifications
  DesignSystem/   couleurs, boutons, Fonte, dessins de charge
  Resources/      icône, déclaration de confidentialité
CarnetTests/
Config/           droits de l'app (HealthKit)
docs/             décisions, règles des écrans, feuille de route, maquettes, captures
```

Le projet utilise les dossiers synchronisés de Xcode : un fichier ajouté dans `Carnet/` est pris en compte sans modifier le projet.

## À revoir avant une éventuelle publication

- Compte Apple Developer payant (99 $ par an) et politique de confidentialité.
- Règle 5.1.3 d'Apple sur les données de santé et iCloud, y compris pour la sauvegarde de l'iPhone.
- Changer d'équipe de signature peut empêcher l'installation par-dessus l'app existante : exporter les données avant.
- Accueil des nouveaux utilisateurs, accessibilité, traduction.
