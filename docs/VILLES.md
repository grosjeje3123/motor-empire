# La réserve de villes (0.18a1, 0.18a2)

`ville/cartes/index.json` décrit chaque ville : `nom`, `paysage`, `fichier`, `graine`, `parts` (îlots de chaque quartier par rapport à la
ville d'origine) et `rachetables` (id → [i, j, quartier, valeur, face à la mairie, face à la mer, angle, sur une route, distance à la
mairie]). `officielle` est la ville d'origine : son fichier reste gelé.

## Refaire ou agrandir la réserve

```
python3 outils/villes/tirer.py /tmp/cand 1 800              # générateur V5, quantités tirées à ± 20 %, usines en périphérie
cp ville/cartes/officielle.json /tmp/cand/
godot --headless --path . --script res://outils/villes/controler.gd -- /tmp/cand /tmp/rel.json
python3 outils/villes/choisir.py /tmp/cand /tmp/rel.json cote 20
```

1. **tirer.py** : pour chaque graine, une ville et sa version retournée. `doser` fait passer des îlots d'un quartier à son voisin
   jusqu'aux quantités tirées ; `troisieme_usine` place la troisième usine au bord de la ville ; `terrains` règle le nombre de terrains de
   concession ; `terrains_usine` découpe trois champs de deux cases sur deux pour les usines supplémentaires.
2. **controler.gd** : charge chaque ville dans le jeu et relève ce qu'elle contient.
3. **choisir.py** : écarte celles à qui il manque quelque chose (circuit, église, place du marché, mine, cimetière, interlocuteurs,
   équipements, trois terrains d'usine), garde les plus différentes entre elles, leur donne un nom et écrit `index.json`.

Refaire la réserve change les villes des parties sauvegardées : après une sortie publique, ajouter de nouvelles clés au lieu de
remplacer les anciennes.

## Rivière et intérieur (0.18a2)

```
python3 outils/villes/tirer.py /tmp/candr 1 260 riviere     # 136 villes gardées ; interieur : 1 à 1200, 146 gardées
godot --headless --path . --script res://outils/villes/controler.gd -- /tmp/candr /tmp/relr.json
python3 outils/villes/choisir.py /tmp/candr /tmp/relr.json riviere 10
```

- `degager_gare` met la gare au bord de la ville : sans campagne au bout, la voie ferrée ne peut pas sortir. `rive_sud` change en
  pavillons les villas en trop de l'autre rive.
- `"reserve": 2` dans le fichier d'une ville sans mer demande à `Ville` ce que la côte donnait d'office : `case_banque`, tous les
  équipements (quitte à être voisins), `champ_de_foire`, `rues_de_fete`, `quais`, hôtels au parc.
- La rivière suit toujours l'axe u et occupe une rangée de cases ; `quais` vient de ses rives bâties.

## Ajouter un paysage (ou un DLC)

Une ville est un fichier et une ligne d'`index.json`. Le code ne connaît aucune position : tout est lu dans la carte.
