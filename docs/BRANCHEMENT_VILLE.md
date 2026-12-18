# Branchement de la ville officielle sur la partie — 0.6-alpha1

16 décembre 2026. Le moteur économique (`moteur/`, `donnees.json`) est identique octet pour octet à la 0.5.1.

## Ce qui change pour le joueur

- L'écran Ville montre la ville officielle au lieu des six plaques. Glisser pour déplacer, molette pour zoomer.
- Cliquer sur un quartier : sa fiche, comme avant (contour doré sur la carte).
- Cliquer sur un **terrain « À vendre »** : fiche du terrain (emplacement, coût) et bouton « Ouvrir une concession ici ». Les terrains libres du quartier sélectionné sont signalés.
- Une concession ouverte depuis la fiche du quartier, et celles de Montclair, prennent le meilleur terrain libre du quartier.
- Usines : trois tailles selon la capacité (jusqu'à 150, jusqu'à 300, au-delà). Avant la fondation, le terrain de l'usine est signalé « usine à construire ».
- Circulation : les voitures du parc roulant de chaque quartier roulent dans ses rues, en ligne droite, toujours vers le bas de l'écran (les dessins sont vus de trois quarts avant).

## Ce qui ne change pas

- Une concession par entreprise et par quartier, comme le moteur l'impose. L'adresse est **purement visuelle** : la fiche du terrain le dit au joueur.
- Les valeurs de terrain et les dessertes d'usine du JSON ne sont lues par rien. Les brancher sur les ventes est une décision de game design, à prendre plus tard.

## Fichiers

- `jeu/carte.gd` : réécrit. Même interface pour le reste du jeu (signaux `quartier_choisi`, `usine_choisie`, `vide_choisi`, plus `lot_choisi`). L'ancienne carte à plaques n'est plus utilisée.
- `jeu/jeu.gd` : terrain de chaque concession (`lots`), sauvegardé avec la partie ; une ancienne sauvegarde se charge et reçoit les meilleurs terrains libres.
- `jeu/ecrans/ville.gd` : fiche du terrain.
- `ville/ville.gd` : mode jeu (sans concessions ni voitures de démonstration), pose des concessions à la demande, taille des usines, recherche de la parcelle sous un point.
- `jeu/capture.gd` : la partie scriptée achète un terrain précis et vérifie qu'il survit à la sauvegarde.
- `outils/generateur_ville/tests_v5.py` : import corrigé (`generateur_v5`), signalé par GPT.

## Vérifications

- 7 scénarios de concordance : conformes. Test de sauvegarde : bon.
- Partie scriptée complète 1950–1960 dans l'éditeur et avec la version Linux exportée : aucune erreur de script ; terrain choisi attribué, terrain occupé refusé, terrains identiques après reprise.
- Version Windows exportée, non lancée (pas de Windows ici).

## Reste à faire pour la 0.6

- Dessins : centre, bourgeois, station balnéaire ; variantes ouvrières ; mairie, gare, entrepôts, dépôts ; usine 2 × 2.
- Routes principales plus larges, promenade.
- Parties jouées par de vrais joueurs.
