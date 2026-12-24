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

- Dans une séance libre, sans nombre de séries prévu, la saisie reste ouverte.
- Une fois les séries prévues notées, l'écran propose « Exercice suivant » et « Ajouter une série ».
- « Palier atteint » s'affiche selon la règle décrite dans [ARCHITECTURE.md](../ARCHITECTURE.md#double-progression), et de nouveau au début de la séance suivante.

### À surveiller à l'usage

Les reps reprennent la série précédente alors qu'elles baissent souvent avec la fatigue. S'il faut les corriger presque à chaque fois, préremplir avec les reps de la même série à la dernière séance.

## Déroulé d'une séance

**Validé le 24 décembre 2026.** Maquette : [seance.html](maquettes/seance.html)

### Démarrer

- Le modèle fait il y a le plus longtemps est présélectionné : un seul appui suffit.
- Une séance libre commence sans exercice.
- Une seule séance peut être en cours.

### Pendant

- Les exercices se font dans n'importe quel ordre ; le bouton principal ouvre le prochain exercice incomplet.
- Ajouter un exercice ne modifie jamais le modèle.
- Chaque série est enregistrée dès sa validation.

### Terminer

- Confirmation seulement s'il reste des séries prévues.
- Sans aucune série, la séance n'est pas gardée.
- Le bilan affiche la durée, les séries, les paliers et une note facultative. « Reprendre » annule la fin.

### Séance oubliée

- Si la dernière série date de plus de 3 heures, l'app propose à l'ouverture de terminer à l'heure de cette série, ou de reprendre.
- Une séance terminée plus de 3 heures après sa dernière série prend l'heure de cette série comme fin.
- Une séance oubliée sans aucune série est supprimée sans message.

## Style

Les maquettes fixent les règles d'usage, pas l'apparence. Le style de l'app est celui de la décision [011](DECISIONS.md) :

- Une couleur par onglet : jaune pour le jour, rouge pour la muscu, bleu pour les progrès, violet pour les réglages.
- Une donnée absente s'affiche en blanc, une donnée notée en couleur.
- Le dessin suit la charge : disques olympiques de chaque côté d'une barre de 20 kg, haltère qui grossit, colonne de poids, lest ou ballon d'assistance.
- Fonte encourage, sans jamais reprocher un oubli.
- Un palier déclenche une pluie de disques ; le bilan convertit le tonnage en animaux ou en véhicules, à titre de clin d'œil et non de mesure.
