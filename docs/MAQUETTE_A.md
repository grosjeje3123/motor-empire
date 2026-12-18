# Maquette A — casser la grille sans la quitter

17 décembre 2026. Tout se passe dans le rendu (`ville/ville.gd`, `ville/sol.gd`, `ville/volume.gd`, `jeu/carte.gd`).
La carte officielle (`ville/cartes/officielle.json`) et le moteur économique sont inchangés.

## Ce qui a été fait

- **Hiérarchie des voies.** Chaque ligne de la grille reçoit un type d'après ce qui la borde : boulevard (≈ 11 m, contre-allées, bandes plantées, arbres des deux côtés), avenue (≈ 7 m, arbres), rue (≈ 4 m), ruelle pavée (≈ 2 m, une ligne secondaire sur trois), promenade (chaussée côté ville, large digue piétonne côté mer). Les îlots sont donc espacés irrégulièrement. Les voitures suivent la chaussée de chaque voie.
- **Route nationale.** La route de sortie ouest, qui traversait la campagne en ligne droite, est redessinée en courbe vers le nord-ouest. C'est la même liaison du réseau (même départ en ville, même sortie de carte) et des voitures y circulent.
- **Voie ferrée.** Elle part des voies de garage de la gare de marchandises, traverse le boulevard et file vers le bord de la carte sans toucher la ville ni la nationale.
- **Place du marché** devant la mairie (pavés, arbres, étals). **Squares**, **jardins ouvriers** derrière les corons doubles et au milieu du quartier ouvrier, **terrains vagues** en zone industrielle, **jardin public** dans la station.
- **Front de mer.** Digue piétonne, réverbères, rangées de cabines de plage colorées, plage plus large.
- **Campagne.** Champs aux limites irrégulières (partagées entre voisins), cultures en lanières orientées librement, haies, chemins de terre vers les fermes.
- **Composition des îlots (premier pas vers l'approche B).** Centre, quartier bourgeois et station ne sont plus des cubes : chaque îlot est composé de bâtiments séparés (immeubles mitoyens de largeurs et hauteurs variées autour d'une cour, villas dans des jardins, hôtels face à la mer), reproductibles d'une partie à l'autre. Les volumes sont provisoires : chaque type de bâtiment recevra son dessin sans changer la composition.

## Ce qui reste provisoire

- Tous les volumes (immeubles, villas, hôtels, mairie, gare, entrepôts, dépôts, étals, cabines, réverbères) et les arbres.
- Le quartier ouvrier et les pavillons gardent leurs îlots dessinés d'un bloc : la répétition y reste visible tant qu'ils ne sont pas recomposés en bâtiments séparés.
- Les rues transversales coupent la digue de la promenade ; à reprendre avec de vrais dessins.
- Aucune voie ne traverse la ville en biais : ce serait modifier la géométrie de la carte officielle (à faire sur une copie expérimentale si on le décide).

## Vérifications

- Partie scriptée 1950–1960 complète sans erreur ; terrain choisi, terrain occupé refusé, terrains identiques après reprise.
- Moteur économique identique octet pour octet à la 0.5.1.
