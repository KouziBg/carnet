# Feuille de route

Une phase ne commence que lorsque la précédente est validée.

| Phase | Contenu | Validée quand | État |
|---|---|---|---|
| 0. Cadrage | Périmètre et exclusions | Périmètre approuvé | Terminée |
| 1. Repo GitHub | Documentation, modèles d'issues et de PR | Architecture approuvée, repo en ligne | Terminée |
| 2. Prérequis | macOS 26.6 ou plus, Xcode 27, compte Apple gratuit | L'app s'installe sur l'iPhone et lit les pas | À faire |
| 3. Conception | Parcours et règles des écrans | Saisie et déroulé validés sur maquette | Terminée |
| 4. Fondations | Projet, base, export et restauration | Tests verts dans Xcode, données conservées après réinstallation | Codée, à valider |
| 5. Musculation | Exercices, modèles, séances, historique, progression | Utilisée pour toutes les séances pendant deux semaines | Codée, à valider |
| 6. Suivi quotidien | Pas, poids, sommeil | Pas identiques à ceux de Santé, absence de données bien gérée | Codée, à valider |
| 7. Nutrition et accueil | Total du jour, objectif, tableau du jour, rappels | Une journée se note en moins d'une minute | Codée, à valider |
| 8. Usage réel | Corrections, accessibilité, finitions | Un mois d'usage sans perte de données ni crash bloquant | À faire |
| 9. App Store (facultatif) | Compte payant, TestFlight, fiche, soumission | Décision prise après la phase 8 | Non décidé |

Le code des phases 4 à 7 a été écrit avant la phase 2, à la demande du porteur du projet. Rien n'est validé tant que l'app n'a pas tourné sur l'iPhone.

## À vérifier sur l'iPhone

- [ ] Compilation et tests dans Xcode
- [ ] Lecture des pas, avec autorisation acceptée puis refusée
- [ ] Rappels de pesée et de sauvegarde
- [ ] Export vers Fichiers, puis restauration
- [ ] Réinstallation par-dessus sans perte de données
- [ ] Saisie d'une série en moins de 5 secondes, d'une main
- [ ] VoiceOver et grandes tailles de texte

## Points ouverts

- Modèle d'iPhone et version d'iOS, à confirmer (iOS 17 minimum)
- Nom définitif et identifiant de l'app, à fixer avant de saisir de vraies données
