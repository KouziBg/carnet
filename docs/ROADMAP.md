# Feuille de route

Une phase ne commence que lorsque la précédente est validée.

| Phase | Contenu | Validée quand | État |
|---|---|---|---|
| 0. Cadrage | Périmètre et exclusions | Périmètre approuvé | Terminée |
| 1. Repo GitHub | Documentation, modèles d'issues et de PR | Architecture approuvée, repo en ligne | Terminée |
| 2. Prérequis | macOS 26.6 ou plus, Xcode 27, compte Apple gratuit | Une app vide tourne sur l'iPhone et lit les pas | À faire |
| 3. Conception | Parcours, maquettes, schéma relu | Une séance type se note sans friction sur maquette | En cours |
| 4. Fondations | Projet, base, migrations, export et restauration | Tests verts, données conservées après réinstallation | À faire |
| 5. Musculation | Exercices, modèles, séances, historique, progression | Utilisée pour toutes les séances pendant deux semaines | À faire |
| 6. Suivi quotidien | Pas, poids, sommeil | Pas identiques à ceux de Santé, absence de données bien gérée | À faire |
| 7. Nutrition et accueil | Total du jour, objectif, tableau du jour, rappels | Une journée se note en moins d'une minute | À faire |
| 8. Usage réel | Corrections, accessibilité, finitions | Un mois d'usage sans perte de données ni crash bloquant | À faire |
| 9. App Store (facultatif) | Compte payant, TestFlight, fiche, soumission | Décision prise après la phase 8 | Non décidé |

L'export arrive dès la phase 4, avant toute vraie donnée : c'est la seule protection propre à l'app.

## Avancement de la phase 3

- [x] Saisie d'une série ([règles](ECRANS.md))
- [x] Démarrer et terminer une séance ([règles](ECRANS.md#déroulé-dune-séance))
- [ ] Modèles de séance et exercices
- [ ] Historique et progression d'un exercice
- [ ] Tableau du jour et saisies quotidiennes
- [ ] Liste des exercices fournis
- [ ] Relecture du schéma de données

## Points ouverts

- Modèle d'iPhone et version d'iOS, pour confirmer iOS 18 minimum (phase 2)
- Nom définitif et identifiant de l'app, à fixer avant la première installation avec de vraies données (phase 4)
