# Revue du générateur de villes V4 et rendu dans Godot

16 décembre 2026. Fichier revu : `outils/generateur_ville/generateur_v4.py`. Carte de référence : `ville/cartes/v4_littoral_7.json`.
Je n'ai reçu que `generateur.py` et le README : ni `tests.py`, ni le correctif Godot de GPT. Les tests ci-dessous sont les miens, et j'ai adapté le lecteur Godot moi-même. Le moteur économique n'a pas été touché (7 scénarios conformes, sauvegarde bonne).

## 1. Verdict

La V4 règle les défauts de fond de la V3 : la géographie est cohérente et le validateur est solide. **Le générateur n'est plus le facteur limitant ; ce sont les dessins.** Je propose une V5 courte (section 4), puis de figer la carte littorale et d'arrêter les itérations sur le générateur.

## 2. Ce que j'ai vérifié

### Robustesse (915 cartes, mes mesures)

| | Intérieur | Rivière | Littoral |
|---|---|---|---|
| Cartes obtenues | 305 / 305 | 305 / 305 | 305 / 305 |
| Réussite au premier essai | 81 % | 73 % | 73 % |
| Tentatives en moyenne / au pire | 1,22 / 4 | 1,38 / 5 | 1,32 / 5 |
| Durée moyenne | 25 ms | 23 ms | 23 ms |

Ces chiffres recoupent ceux annoncés par GPT. Les rejets viennent surtout des vides enclavés. Même graine, même fichier.

### Validateur

J'ai abîmé des cartes valides de 27 façons (10 graines × 3 types), en mode normal et avec `python -O` : mêmes résultats dans les deux modes.

- **Les cinq trous de la V3 sont bouchés** : famille inconnue, famille incohérente avec le quartier, valeur fausse (même plausible), campagne manquante, route qui s'arrête en plein champ. Une route de sortie coupée n'est acceptée que si elle s'arrête à un carrefour et qu'il reste trois sorties, ce qui est une carte valide.
- Les nouvelles règles sont bien contrôlées : industrie sur le front de mer, concessions voisines, facteurs de valeur incohérents, ferme sans voie, tracé d'eau invalide.
- Une clé supplémentaire est acceptée, comme demandé.
- **Un trou mineur** : une rue retirée entre deux îlots distincts passe une fois sur deux. Rien n'exige qu'une rue sépare deux îlots voisins non fusionnés.

### Morphologie (305 graines par type)

| Mesure | V3 littoral | V4 littoral |
|---|---|---|
| Ouvrier voisin de l'industrie | 0 % | 100 % |
| Bourgeois voisin du front de mer | 1 % | 100 % |
| Industrie sur le front de mer | toujours | jamais |
| Cases urbaines | 87 à 95 | 141 à 172 |
| Cases de cœur (entourées de ville) | — | 47 % |
| Dispositions d'usines | 2 | 42 |
| Écart entre les usines | 3 îlots | 9,5 îlots |

La ville fluviale est maintenant une vraie ville sur deux rives (41 cases sur l'autre rive, 2 ponts, 9 cases industrielles en berge), distincte de la ville intérieure. Plus aucun vide enclavé.

## 3. Ce que montre le rendu

Le lecteur Godot lit maintenant les formats 3 et 4 : campagne sans quartier ni variante, parcelles de 1 à 3 cases, parc, clés supplémentaires. Les trois cartes V4 et l'ancienne carte V3 se chargent sans erreur.

Quatre constats, par ordre d'importance :

1. **La zone industrielle est une mer de petites usines identiques.** Elle compte 37 à 55 cases, soit un tiers de la ville, plus que le centre (28 à 34). Sur la graine 7, on voit 27 fois le même atelier, et les deux vraies usines s'y perdent.
2. **87 % des cases bâties sont dans des îlots fusionnés** (2 × 2 essayé en premier). Faute de dessins à ces tailles, je pose 2 ou 4 îlots simples sans rue entre eux : les quartiers deviennent des blocs compacts et répétitifs. La cause est le plafond de 40 à 70 îlots bâtis, que j'avais fixé pour une ville plus petite : il n'a plus de sens.
3. **La moitié de la ville est en volumes unis** : centre (28 cases), front de mer (17), bourgeois (14) sur la graine 7.
4. **La campagne fonctionne** : grandes parcelles, champs en lanières, haies, bois regroupés. Les arbres restent provisoires.

### Emplacements

- La valeur des terrains varie maintenant vraiment : de 1,28 à 2,69, avec environ 1,0 d'écart sur une même carte.
- **Le facteur `angle` est vrai pour 100 % des terrains** : sur une grille, tout coin d'îlot est un carrefour. Il ne distingue rien.
- `face_mairie` ne concerne que 3 % des terrains et `face_mer` 7 % : sur beaucoup de cartes, aucun terrain n'a ces atouts.
- Sur le littoral, les deux sites d'usine n'ont que 0,05 d'écart de valeur : ils sont à des endroits différents mais se valent.

### Squelette

74 cases sont urbaines dans plus de 90 % des graines, et il y a toujours 4 sorties. Le type de ville reste reconnaissable, comme GPT le dit lui-même. Pour la démo, qui n'utilise qu'une carte, ce n'est pas un problème.

## 4. Consignes pour une V5 courte

```
Motor Empire — générateur de villes V5 (dernière passe avant de figer la carte)

Garde le format 4, le validateur et tous les tests. Passe "version" à 5.

1. Fusion d'îlots. Supprime le plafond de 40 à 70 îlots bâtis. À la place : 20 % au plus des cases bâties appartiennent à un îlot fusionné, et seulement en 1×2 ou 2×1. Les tailles 2×2 et plus sont réservées aux lieux uniques (usines, parc, gare, mairie et sa place).

2. Zone industrielle. 20 à 26 cases au plus, jamais plus grande que le centre. Ajoute un champ "sous_type" aux îlots industriels, parmi : atelier, entrepot, depot, et un lieu unique "gare_marchandises" (2×2 ou 2×3, famille "gare") dans la zone. Deux îlots industriels voisins n'ont jamais le même sous-type.

3. Facteur "angle". Redéfinis-le : vrai seulement si le terrain est au croisement de deux routes principales, ou au coin extérieur de son quartier. Vise 15 à 35 % des terrains.

4. Atouts garantis. Sur chaque carte : au moins un terrain de concession face à la mairie ; sur le littoral, au moins deux terrains face à la mer.

5. Sites d'usine distincts. Ajoute à chaque terrain d'usine un champ "desserte" (route_sortie, quai, voie_ferree, quartier_ouvrier), différent pour les deux sites, et un écart de valeur d'au moins 0,25.

6. Validateur. Deux îlots urbains voisins et distincts sont toujours séparés par une rue.

7. Rapport de tests : ajoute, par type, la part de cases fusionnées, la taille de chaque quartier et la part de terrains ayant chaque facteur.
```

## 5. Dessins, par priorité

1. **Planche 2** (bourgeois, centre, station balnéaire), déjà rédigée : elle remplace 59 volumes sur la graine 7.
2. **Planche industrie** : atelier, entrepôt, dépôt, au lieu de trois copies de la petite usine.
3. **Mairie et sa place**, **usine pour terrain de 2 × 2** au nouvel angle.
4. Variantes ouvrier et pavillons, îlots 1 × 2, arbres, ferme, parc.
