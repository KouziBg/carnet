# Écrans

Règles validées sur maquette. Les maquettes de `docs/maquettes/` servent à tester l'usage ; leur code n'est pas repris dans l'app.

## Saisie d'une série

**Validé le 24 décembre 2026.** Maquette : [saisie-serie.html](maquettes/saisie-serie.html)

**Objectif :** noter une série en 5 secondes, d'une main. Une série identique à la précédente se note en un seul geste.

### Disposition

- **En haut :** les exercices de la séance avec leur avancement, puis les séries du jour face à celles de la dernière séance.
- **En bas, à portée de pouce :** charge, reps, RIR, échauffement et validation. Le panneau ne bouge pas pendant la saisie.
- La série en cours reste toujours visible, même sur un petit iPhone.
- Le sens de la charge est écrit sous le nom de l'exercice (avec la barre, un haltère, lest ajouté).

### Préremplissage

1. Charge et reps de la dernière série de travail du jour.
2. À défaut, celles de la première série de la dernière séance.
3. RIR vide et échauffement désactivé à chaque nouvelle série.

L'incrément n'est jamais appliqué automatiquement, même après un palier atteint.

### Saisie

- Boutons − et + : l'incrément de l'exercice pour la charge, 1 pour les reps.
- Toucher la valeur ouvre un clavier numérique ; le premier chiffre remplace la valeur.
- Reps : de 1 à 100. Charge : de 0 à 500 kg, et jusqu'à −200 kg pour une assistance au poids du corps.
- RIR facultatif : 0, 1, 2, 3 ou 4+. Le toucher à nouveau l'efface.

### Erreurs

- Après une validation, la suivante est ignorée pendant 0,6 seconde, contre les doubles appuis.
- « Annuler » reste affiché 6 secondes après une validation ou une suppression, sans masquer les séries.
- Toucher une série notée permet de la modifier ou de la supprimer.

### Fin d'exercice

- Une fois les séries prévues notées, l'écran propose « Exercice suivant » et « Ajouter une série ».
- « Palier atteint » s'affiche selon la règle décrite dans [ARCHITECTURE.md](../ARCHITECTURE.md#double-progression), et de nouveau au début de la séance suivante.

### À surveiller à l'usage

Les reps reprennent la série précédente alors qu'elles baissent souvent avec la fatigue. S'il faut les corriger presque à chaque fois, préremplir avec les reps de la même série à la dernière séance.
