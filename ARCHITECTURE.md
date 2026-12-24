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
   ├── lit et écrit ──► Données (SwiftData) ──► base locale
   │
   ├── appelle ───────► Domaine (calculs purs)
   │
   └── appelle ───────► Services : HealthKit, notifications, export
```

| Couche | Rôle | Règle |
|---|---|---|
| Interface | Un dossier par fonctionnalité | Lecture directe de la base permise ; aucun calcul métier dans une vue |
| Domaine | Progression, 1RM, moyennes, règles de date | N'importe ni SwiftUI, ni SwiftData, ni HealthKit |
| Données | Modèles, migrations, écritures | Seule couche qui définit le schéma |
| Services | Accès à HealthKit, aux notifications et aux fichiers | Derrière un protocole, pour être remplacés dans les tests |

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
| `WorkoutTemplate` | nom, position |
| `TemplateExercise` | modèle, exercice, position, nombre de séries prévu |
| `WorkoutSession` | début, fin, `dayKey`, nom du modèle copié, note |
| `SessionExercise` | séance, exercice, position, copie de `repMin`, `repMax`, incrément et séries prévues |
| `SetEntry` | exercice de séance, position, reps, charge (g), échauffement, RIR optionnel, heure |

```
WorkoutTemplate 1 ── n TemplateExercise n ── 1 Exercise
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
| `DailyNutrientTotal` | `dayKey`, code du nutriment, quantité | jour + nutriment |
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
- **La restauration remplace tout.** Ordre : valider le fichier entier, demander confirmation, proposer un export de l'état actuel, puis écrire en une seule opération. En cas d'erreur, la base reste intacte.
- Le JSON n'est pas chiffré : l'app le signale au moment de l'export.

La base est aussi incluse par défaut dans la sauvegarde de l'iPhone, si l'utilisateur l'a activée.

## Migrations

- Le schéma est versionné dès la première version installée.
- Une fois une version installée avec de vraies données, son schéma ne se modifie plus : on en crée une nouvelle.
- Chaque migration a un test qui part d'une base fictive de la version précédente.
- Un ancien export JSON doit rester restaurable.

## Tests

| Niveau | Cible |
|---|---|
| Unitaires | Tout le domaine : paliers, 1RM, moyennes, dates, changements d'heure et de fuseau |
| Intégration | Migrations, contraintes d'unicité, aller-retour export puis restauration |
| Interface | Noter une séance, saisir le poids, restaurer un export |
| Manuel, sur iPhone | HealthKit, notifications, réinstallation par-dessus |

## Structure du repo

Présent dès maintenant :

```
README.md
ARCHITECTURE.md
.gitignore
docs/
  DECISIONS.md
  ECRANS.md       règles des écrans validés
  ROADMAP.md
  maquettes/      prototypes jetables, hors app
.github/
  pull_request_template.md
  ISSUE_TEMPLATE/
    bug.md
    fonctionnalite.md
```

Prévu en phase 4, à ne pas créer avant :

```
Carnet.xcodeproj
Carnet/
  App/            point d'entrée, navigation
  Features/       Today, Workout, Nutrition, Weight, Sleep, Steps, Settings
  Domain/         calculs purs
  Data/           modèles, migrations, catalogue d'exercices
  Services/       HealthKit, notifications, export
  Resources/      textes, couleurs, icônes
CarnetTests/
CarnetUITests/
```

## À revoir avant une éventuelle publication

- Compte Apple Developer payant (99 $ par an) et politique de confidentialité.
- Règle 5.1.3 d'Apple sur les données de santé et iCloud, y compris pour la sauvegarde de l'iPhone.
- Changer d'équipe de signature peut empêcher l'installation par-dessus l'app existante : exporter les données avant.
- Accueil des nouveaux utilisateurs, accessibilité, traduction.
