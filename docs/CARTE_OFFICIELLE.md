# Carte officielle — version 0.7 (17 décembre 2026)

- Fichier : `ville/cartes/officielle.json`, empreinte SHA-256 `a9d8553ca95badc4d5f41514515a40c81fc91eec2076e86784079c13acf00681`.
- Produite par `outils/carte_07.py` à partir de la carte gelée 0.6 (`outils/officielle_06.json`, ci-dessous) : sept îlots remplacés par des terrains, facteurs et valeurs calculés par les fonctions du générateur V5.
  - t17 : centre, face à la mairie (valeur 2,41) ; t18 : centre, côté bourgeois (1,40) ; t19 : industriel, à côté de la gare (1,98).
  - t20 : usine Adler (2 × 2, desserte « voie ferrée », valeur 2,29), à la place de quatre îlots industriels sous l'usine Minerva.
- 18 terrains de concession : 4 au centre (2 face à la mairie), 3 au front de mer (2 face à la mer), 3 en industriel, 3 en ouvrier, 3 en pavillons, 2 en bourgeois. Le moteur les lit (règles 0.7, voir MOTEUR.md, section 13).

## Carte 0.6 — gelée le 16 décembre 2026

- Fichier : `ville/cartes/officielle.json` (format 5, ville littorale, graine 7).
- Empreinte SHA-256 : `9b86dd50efde35cee2b6522de33baf558925c6c7e5b64f811a3f16f7831cc186`
- Produite par `outils/generateur_ville/generateur_v5.py` : `generate(7, "littoral")`, en une seule tentative. Le fichier fourni par GPT et ma régénération sont identiques à l'octet.
- **Le jeu embarque ce fichier ; il ne régénère jamais la ville.** Le tirage dépend du module `random` de Python, qui n'est pas garanti identique d'une version à l'autre.
- Toute modification passe par une décision explicite et un nouveau fichier, avec nouvelle empreinte.

## Contenu

148 cases urbaines, 110 îlots bâtis, 74 parcelles de campagne, 343 segments de voie, 4 sorties.

| Quartier | Cases | Remarque |
|---|---|---|
| Ouvrier | 38 | le plus grand ; touche l'industrie et l'usine Montclair |
| Centre | 28 | mairie au cœur |
| Industriel | 26 | 3 ateliers, 5 entrepôts, 4 dépôts, gare de marchandises, 2 usines |
| Pavillons | 23 | |
| Front de mer | 23 | promenade sur toute la côte bâtie |
| Bourgeois | 10 | le plus petit ; entre le centre et la station |

- 15 terrains de concession : 1 face à la mairie, 2 face à la mer.
- Usine Minerva : desserte « route de sortie », valeur 2,39. Usine Montclair : desserte « quartier ouvrier », valeur 1,60.

## Ce qui reste hors du gel

Les dessins, la largeur des routes, la circulation et le branchement de la carte sur la partie. Les valeurs de terrain et les dessertes ne sont pas encore lues par le moteur économique.
