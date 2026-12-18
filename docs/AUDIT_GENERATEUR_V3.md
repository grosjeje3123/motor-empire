# Audit du générateur de villes V3 et rendu dans Godot

16 décembre 2026. Fichier audité : `outils/generateur_ville/generateur.py` (V3, 255 lignes).
Carte de référence : littorale, graine 7 (`ville/cartes/littoral_7.json`).
Le moteur économique n'a pas été touché : les 7 scénarios de concordance et le test de sauvegarde passent toujours.

## 1. Verdict

Le générateur est **techniquement sain et intégrable** : aucune graine en échec sur 909, cartes reproductibles, et son JSON se charge dans Godot sans retouche. Le rendu réel fonctionne avec nos tuiles.

Il n'est **pas encore bon comme ville**. Trois défauts de fond, par ordre d'importance :

1. **Sur la carte littorale, les quartiers sont mal placés les uns par rapport aux autres.** Les deux usines sont sur la promenade de front de mer, collées à la station balnéaire ; le quartier ouvrier est à l'autre bout de la ville, à 15 îlots de l'industrie ; le quartier bourgeois est à 9,5 îlots de la mer.
2. **La ville est une croix maigre**, toujours la même : des bras de 2 îlots de large le long des deux axes. Les cartes intérieure et fluviale, elles, laissent un vide enclavé au milieu de la ville deux fois sur trois.
3. **La carte fluviale est la carte intérieure avec une bande bleue** : même ville dans 67 % des graines, rien ne touche la rivière.

Recommandation : garder le format et le code, demander une V4 ciblée sur la morphologie (section 8), et avancer en parallèle sur les dessins manquants (section 6), qui sont aujourd'hui le premier frein visuel.

## 2. Conformité au cahier des charges V3

| Point demandé | État | Constat |
|---|---|---|
| 1. Contour organique, 3 à 4 routes de sortie, faubourgs le long des routes, contour variable, une seule agglomération | Partiel | 200 contours distincts sur 200 graines, 4 sorties, ville d'un seul tenant. Mais le squelette est fixe : 37 cases sont urbaines dans plus de 90 % des graines, et la forme générale ne change pas. |
| 2. Campagne (champ, pré, ferme, bois), coins de verdure, pas de desserte exigée | Partiel | Les quatre sous-types sont là et exemptés de desserte. Le « coin de verdure » est une colonne d'un îlot de large en pré : invisible. Chaque case de campagne est un îlot 1 × 1 avec sa variante, ce qui donne un damier (corrigé au rendu, voir section 5). |
| 3. 2 terrains de concession par quartier, 3 terrains libres au plus, usines de 2 × 2 en bordure et sur une route de sortie | Conforme | 13,4 terrains par carte en moyenne, 15 au plus. Usines 2 × 2 sur route. Réserve : sur le littoral, elles sont à 3 îlots l'une de l'autre, pas aux deux bouts de la zone. |
| 4. Front de mer touristique, promenade en route ; ponts qui mènent quelque part | Partiel | La promenade est bien une route, le quartier touristique longe la côte (7 cases de front en moyenne). Mais l'industrie occupe presque autant de front (6,4 cases). Les ponts mènent à une route de sortie, jamais à un quartier. |
| 5. Tests ajoutés | Conforme | Les cinq tests demandés existent. Voir leurs limites en section 3. |
| Format JSON inchangé | Conforme | Seul ajout : `sous_type` sur les îlots de campagne. |

## 3. Code et tests

### Ce qui tient

- **909 cartes générées, 0 échec** : 300 graines par type, plus trois graines extrêmes (un million, 2³¹ − 1, 123 456 789). Graines négatives et très grandes acceptées.
- **Rapide** : 33 à 42 ms par carte en moyenne, 90 ms au pire.
- **Reproductible** : même graine, même fichier, à l'octet près.
- Mes contrôles indépendants (ville d'un seul tenant, desserte de chaque parcelle, aucun recouvrement) passent sur 600 cartes.

### Ce qu'il faut savoir sur « 150 / 150 »

`generate()` appelle `validate()` lui-même et **réessaie en silence jusqu'à 200 fois**. Une carte renvoyée a donc forcément passé les tests : le score ne peut être que de 100 %. Le vrai indicateur est le nombre de tentatives :

| Type | Tentatives en moyenne | Au pire | Graines qui échouent au premier essai |
|---|---|---|---|
| Intérieur | 1,6 | 6 | 34 % |
| Rivière | 1,5 | 5 | 34 % |
| Littoral | 1,1 | 3 | 7 % |

La marge est large (6 essais au pire pour 200 permis). Le rejet vient presque toujours de « quartier trop petit ».

### Tests de mutation

J'ai abîmé volontairement des cartes valides (12 graines × 3 types) pour voir si `validate()` s'en aperçoit. **13 dégâts sur 18 sont détectés** : îlot sans rue, îlots superposés, îlot dans la mer, variantes identiques voisines, concessions ou usine manquantes, pont retiré, quartier inconnu, îlot déplacé hors de la ville, classe de voie inconnue, usine hors zone industrielle, mairie retirée, sous-type inconnu.

**Cinq dégâts passent inaperçus :**

- une famille d'îlot inconnue (`"gare"`) ;
- un îlot bourgeois dans le quartier ouvrier (famille et quartier incohérents) ;
- une valeur de terrain négative ;
- une case de campagne sur cinq manquante (trous dans la carte) ;
- une route de sortie coupée avant le bord : il en reste trois, la règle est satisfaite, et rien n'interdit une route qui s'arrête en plein champ.

### Fragilités du code

- **Les contrôles sont des `assert`.** Lancé avec `python -O`, Python les ignore tous : j'ai vérifié qu'une carte vidée de ses terrains et de presque tous ses îlots passe alors `validate()`. Il faut de vraies exceptions.
- **Le coloriage des variantes est récursif**, une profondeur par îlot : 417 au plus aujourd'hui pour une limite Python de 1 000. Une grille de 32 × 32 planterait. Son retour arrière est exponentiel dans le pire cas, même si rien ne l'a montré ici.
- `validate()` exige **exactement** les huit clés du fichier : impossible d'ajouter un champ (`version`, `nom`) sans le casser.
- Les tailles 2 × 3 et 3 × 3 sont acceptées mais **jamais produites** : pas de grand îlot pour un parc ou une gare.
- La reproductibilité repose sur le module `random` de Python, stable en pratique mais pas garanti d'une version à l'autre. Conséquence pratique : **le jeu doit embarquer les fichiers JSON**, pas régénérer les villes.
- Code très dense (indentation d'un espace, noms d'une lettre, lignes de 300 caractères) : difficile à relire et à corriger.

## 4. Morphologie urbaine (200 graines par type)

### Forme de la ville

| Mesure | Intérieur | Rivière | Littoral |
|---|---|---|---|
| Cases urbaines | 87 à 95 | 87 à 95 | 87 à 95 |
| Indice de découpe du contour (1 = carré plein) | 1,63 | 1,63 | 2,05 |
| Vide enclavé au milieu de la ville | 65 % des cartes | 67 % | 0 % |
| Cases urbaines au bord d'une route principale | 58 % | 58 % | 64 % |
| Routes principales en rase campagne | 34 % | 35 % | 23 % |
| Mairie sur une route principale | 100 % | 100 % | 100 % |
| Écart entre la mairie et le barycentre de la ville | 1,1 îlot | 1,1 | 2,6 |

- **Littoral** : une croix. Bras ouvrier à l'ouest, pavillons au nord, bourgeois au sud, et un ruban touristique d'un seul îlot de profondeur qui descend la côte. Les bras font 2 îlots de large.
- **Intérieur et rivière** : la ville pousse en anneau autour d'un pré enclavé (deux cartes sur trois), l'industrie formant une bande d'un îlot entre les deux usines. Quand l'anneau se referme sans vide, comme pour la graine 7, la ville est compacte et c'est la meilleure des trois.

### Cohérence des quartiers

| Mesure | Intérieur | Rivière | Littoral |
|---|---|---|---|
| Ouvrier voisin de l'industrie | 100 % | 100 % | **0 %** |
| Écart ouvrier – industrie | 8,6 îlots | 8,6 | **15,0** |
| Industrie voisine du quartier touristique | 100 % | 100 % | **100 %** |
| Bourgeois voisin du quartier touristique | 100 % | 100 % | **1 %** |
| Quartier bourgeois coupé en plusieurs morceaux | 22 % | 22 % | 8 % |
| Taille du quartier bourgeois | 5 à 11 cases | 5 à 12 | 5 à 15 |

- Sur le littoral, c'est l'inverse d'une station du Nord : à Wimereux ou au Touquet, les villas regardent la mer et l'industrie est en retrait. Ici les usines ont la vue sur mer, les villas sont dans les terres.
- Ma consigne de la V1 (« l'industrie longe l'eau ») visait la rivière ou un canal ; elle a été appliquée à la mer. C'est à corriger dans la consigne, pas seulement dans le code.
- Les petits quartiers sont mangés par les terrains : graine 7, le quartier des pavillons compte 4 îlots bâtis pour 3 terrains de concession, le quartier bourgeois 4 pour 2.
- Hors littoral, le quartier « touristique » n'a pas de raison d'être visible : c'est un coin de ville comme un autre. Il lui faut un motif (parc thermal, gare, champ de courses).

### Emplacements commerciaux et industriels

- **Concessions** : 52 % sont sur une route principale. La `valeur` ne prend que trois vrais niveaux (1,0 de base, + 0,4 sur une route, + 0,5 au centre, plus un bruit de 0,15). Elle ignore la richesse du quartier, les angles de rue, la place de la mairie, la promenade. Quatre terrains par carte en touchent un autre.
- **Usines, littoral** : seulement 2 dispositions possibles sur 200 graines, toujours au même endroit, les deux usines à 3 îlots l'une de l'autre. Aucun choix, aucune différence entre les deux sites.
- **Usines, intérieur** : 12 dispositions, les usines à 7,5 îlots d'écart aux deux bouts de la bande industrielle. C'est ce qu'on veut.
- En l'état, la carte ne crée **pas encore d'intérêt stratégique** : les emplacements se valent presque tous. Ce n'est pas bloquant tant que le moteur économique n'utilise pas la valeur d'emplacement (prévu après le jalon), mais il faut y penser avant de figer le format.

## 5. Rendu dans Godot

### Ce qui a été fait

Une scène séparée, qui ne dépend pas de la partie en cours :

```
godot --path . res://ville/essai_ville.tscn -- --carte=littoral_7
```

Glisser pour déplacer, molette pour zoomer, touche N pour les noms. Cartes fournies : `littoral_7`, `littoral_3`, `interieur_7`, `riviere_7`.

- `ville/ville.gd` : charge et contrôle le JSON, pose îlots, usines, concessions, bosquets, fermes et voitures, triés par profondeur.
- `ville/sol.gd` : dessine le sol (herbe, champs, eau, plage, trottoirs, terrains, rues) dans le repère du plan.
- `ville/volume.gd` : volume de maquette pour les familles pas encore dessinées.
- `ville/essai_ville.gd`, `ville/etiquettes.gd` : caméra, noms, captures.

### Compatibilité du JSON

- **Les quatre cartes se chargent sans aucune retouche.** `ville.gd` refuse un fichier mal formé avec la liste des problèmes.
- Godot lit tous les nombres JSON en flottants : je les reconvertis en entiers au chargement. Rien à changer côté générateur.
- Le champ `quartier` des cases de campagne est un remplissage (le quartier le plus proche) : le rendu l'ignore, le jeu devra l'ignorer aussi.
- Les 293 cases de campagne font 80 % du fichier (79 ko). Sans gravité.

### Campagne

- **Champs** : chaque case est découpée en deux ou trois lanières de cultures (blé, luzerne, labour), orientées selon la variante. Rendue telle quelle, la campagne était un damier.
- **Prés** : l'herbe du fond, sans variante, pour la même raison.
- **Bois** : un bosquet par case, trois variantes. Arbres provisoires dessinés par mon code, trop « jouet » pour la direction artistique.
- **Fermes** : cour et deux volumes de maquette, en attendant un dessin.

### Deux points techniques

- Le moteur de rendu « Compatibility » de Godot ne lisse pas les bords des formes dessinées (j'ai essayé le lissage 2D : refusé). Le sol est donc rendu une fois dans une texture, que le filtrage lisse ; de près, le rendu repasse en vectoriel pour rester net.
- La scène n'est **pas encore branchée sur le jeu** : la carte de la partie utilise toujours les six plaques. Restent à faire : sélection d'un quartier au clic, concessions et usines liées à la partie, circulation tirée du parc roulant.

### Ce que je n'ai pas vérifié

- Les captures sont faites avec un rendu logiciel. Je n'ai mesuré ni la fluidité sur une vraie carte graphique, ni la version web.
- La texture du sol fait environ 4 070 × 3 720 pixels ; à surveiller sur les appareils modestes.

## 6. Dessins manquants (carte littorale, graine 7)

Par ordre de priorité :

| Priorité | Dessin | Besoin sur cette carte | Aujourd'hui |
|---|---|---|---|
| 1 | Îlots centre-ville | 23 cases | volume beige |
| 1 | Îlots front de mer | 13 cases | volume clair |
| 1 | Îlots bourgeois | 4 cases | volume gris-bleu |
| 1 | Mairie et sa place | 1 | volume plus haut |
| 2 | 2e et 3e variantes ouvrier, pavillons, industriel | 15 îlots concernés | 1re variante retournée (lumière inversée) ou répétée |
| 2 | Usine sur terrain de 2 × 2, au nouvel angle, en 3 stades | 2 | usine actuelle agrandie |
| 3 | Îlots allongés 1 × 2 et 2 × 1 (et 2 × 2 sur d'autres graines) | 8 îlots | deux îlots simples côte à côte |
| 3 | Arbres et bosquets | 80 cases | arbres provisoires |
| 3 | Ferme | 3 | volumes |
| 4 | Terrain à vendre (palissade, panneau), pont, cabines de plage | — | sol nu |

- Les planches 1 à 3 de cette liste sont de la génération d'images ; la planche 2 (bourgeois, centre, station balnéaire) est déjà rédigée.
- L'îlot « industriel » actuel est une petite usine : dix exemplaires autour des deux vraies usines les noient. Les variantes devraient être des ateliers, entrepôts et dépôts.

## 7. Échelle

Mesures faites sur les dessins et sur les captures.

- **Un îlot fait environ 18 m de côté** à l'échelle de ses maisons (estimation d'après la hauteur des portes). C'est une miniature : 8 maisons par îlot. Cohérent d'un îlot à l'autre.
- **Rues** : la chaussée fait 0,22 îlot, soit environ 4 m, le trottoir 1 m. Deux voitures s'y croisent tout juste. Les routes principales ont la même largeur que les rues : seule la ligne centrale les distingue. À élargir, ce qui demandera un pas de grille plus grand le long des routes.
- **Voitures dans la rue** : justes par rapport aux maisons.
- **Concession** : dans mon essai précédent, elle était environ 1,4 fois trop grande (sa voiture d'exposition faisait une fois et demie celles de la rue). Ramenée à 0,58 îlot : la voiture d'exposition fait 1,1 fois celles de la rue.
- **Usine** : à l'échelle exacte de ses voitures garées, elle ne couvrirait que 62 % d'un terrain de 2 × 2. Je l'ai agrandie de 16 % : elle en couvre 72 %, et ses voitures garées sont un peu plus grosses que celles de la rue. Un dessin fait pour 2 × 2 réglera les deux.
- **Angle** : les îlots et la concession sont au même angle (pentes de 0,60 à 0,67). L'usine ne l'est pas (0,51 d'un côté, 0,65 de l'autre) : ses clôtures ne sont pas parallèles aux bords du terrain.

## 8. Consignes pour la V4 du générateur

À transmettre telles quelles.

```
Motor Empire — générateur de villes V4

Garde le format JSON, la graine reproductible et tous les tests actuels. Ajoute une clé "version": 4.

A. Placement des quartiers (carte littorale d'abord)
1. L'industrie quitte le front de mer. Elle va à une extrémité de la ville, côté terre, le long d'une route de sortie. Aucune case industrielle ne touche la promenade.
2. Le quartier ouvrier touche la zone industrielle (au moins 3 côtés d'îlots communs).
3. Le quartier bourgeois touche le quartier touristique et se trouve à 3 îlots de la mer au plus.
4. Le quartier touristique fait 2 îlots de profondeur sur au moins la moitié de son front.
5. Les deux usines sont à 6 îlots d'écart au moins, aux deux bouts de la zone industrielle, et leurs sites diffèrent : l'un sur une route de sortie, l'autre contre le quartier ouvrier.

B. Forme de la ville
6. Les faubourgs font au moins 3 îlots de large près du centre et s'amincissent vers le bord. Comble les angles entre les axes.
7. Aucun vide enclavé dans la ville. Un vide voulu devient un grand îlot de famille "parc" (2×2, 2×3 ou 3×3), rattaché à un quartier.
8. Chaque quartier est d'un seul tenant et compte au moins 8 cases ; les terrains n'occupent pas plus d'un tiers de ses cases.
9. Hors littoral, le quartier touristique a un motif : un grand îlot "parc" ou "gare" en son centre.

C. Carte fluviale
10. La rivière traverse la ville ou la borde : au moins 4 îlots urbains au bord de l'eau, la zone industrielle sur la berge, et un quartier (ou un faubourg d'au moins 6 îlots) sur l'autre rive, relié par les ponts. Elle ne doit plus être la carte intérieure avec une rivière ajoutée.

D. Campagne
11. Regroupe les cases de campagne en parcelles de plusieurs cases (jusqu'à 3×3) portant un identifiant "parcelle" commun, au lieu d'îlots 1×1 coloriés. Supprime "variante" et "quartier" pour la campagne.
12. Le coin de verdure fait au moins 2 cases de large et contient un bois ou un parc.
13. Chaque ferme touche une route ou une rue ; les bois restent à 1 case au moins des usines.

E. Terrains
14. Deux terrains de concession ne se touchent jamais.
15. La valeur d'un terrain se calcule à partir de facteurs écrits dans le fichier : "sur_route", "angle" (deux rues se croisent), "face_mairie", "face_mer", "distance_centre". Garde "valeur" comme résultat.

F. Robustesse
16. Remplace tous les assert de validate() par des exceptions explicites (les assert disparaissent avec python -O).
17. Sépare la génération de la validation : generate() renvoie aussi le nombre de tentatives, et un script de test affiche ce nombre par graine.
18. Contrôles à ajouter : famille connue ; famille cohérente avec le quartier ; valeur entre 1 et 3 ; toute case de la grille couverte ou en eau ; aucune route qui s'arrête ailleurs qu'au bord de la carte ou à un carrefour ; quartiers d'un seul tenant ; les règles A à E.
19. validate() accepte des clés supplémentaires au lieu d'exiger exactement la liste.
20. Coloriage des variantes sans récursion.
21. Code lisible : indentation de 4 espaces, noms complets, une instruction par ligne, un commentaire par étape.
```
