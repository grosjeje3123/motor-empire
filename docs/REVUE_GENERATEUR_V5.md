# Revue du générateur de villes V5

16 décembre 2026. Fichiers revus : `generateur.py`, `tests.py` et les cartes du zip V5 (copiés dans `outils/generateur_ville/`). Le moteur économique n'a pas été touché : 7 scénarios conformes, sauvegarde bonne, le jeu se lance.

## Verdict

**Aucun problème bloquant. La V5 est acceptée et la carte littorale graine 7 est gelée** (`docs/CARTE_OFFICIELLE.md`). Pas de V6.

## Vérifications

- **Tests de GPT relancés tels quels** : 315 cartes sur 315, tentatives moyennes 2,34 / 2,02 / 2,29, maximum 13 ; 249 mutations sur 249 en mode normal et avec `python -O`. Chiffres identiques à ceux annoncés.
- **`littoral.json` fourni = `generate(7, "littoral")`** à l'octet près, obtenu en une tentative.
- **Mes tests, 915 cartes** (300 graines + 5 extrêmes par type) : aucun échec ; 2,1 à 2,3 tentatives en moyenne, 9 à 13 au pire ; 5 à 6 % des graines demandent plus de 5 essais. Les rejets viennent surtout de la cible d'angles (15 à 35 %) et des vides enclavés. Durée moyenne 52 à 60 ms, 423 ms au pire : sans conséquence, la carte est embarquée.
- **Mes 36 mutations** (les 27 de la V4 et 9 nouvelles : rue retirée entre deux îlots voisins, sous-types industriels voisins identiques, sous-type inconnu, gare hors industrie, gare sans lieu, dessertes échangées, angle vrai partout, îlot ordinaire agrandi en 2 × 2, face_mer effacé) : toutes détectées, dans les deux modes. La seule exception est une route de sortie coupée à un carrefour, qui laisse trois sorties : c'est une carte valide.

## Les sept consignes, mesurées

| Consigne | Mesure sur 915 cartes |
|---|---|
| 1. Fusion | 12 à 20 % des cases ordinaires, en 1 × 2 ou 2 × 1 seulement |
| 2. Industrie | 22 à 26 cases, toujours ≤ centre ; 3 sous-types (une seule carte en a 2) ; le plus fréquent fait 44 % ; une gare par carte |
| 3. Angle | 25 à 27 % des terrains |
| 4. Atouts | au moins 1 concession face à la mairie partout ; au moins 2 face à la mer sur le littoral |
| 5. Usines | dessertes toujours différentes ; écart de valeur 0,47 à 1,03 |
| 6. Rue entre voisins | contrôlée |
| 7. Rapport | fourni par graine et par type |

## Ce qu'il faut garder en tête

- **La répétition s'est déplacée.** Le quartier ouvrier a absorbé l'ancienne surface industrielle : 35 à 52 cases sur le littoral, 38 sur la carte officielle. C'est géographiquement juste pour une ville du Nord, mais c'est maintenant là que le même coron revient le plus : les variantes ouvrières montent en priorité.
- **Le quartier bourgeois est petit** : 10 à 21 cases sur le littoral, 10 sur la carte officielle. Acceptable pour une station ; à surveiller si le moteur lui donne beaucoup d'acheteurs.
- **La meilleure concession est presque toujours au centre** (100 % des cartes intérieures et fluviales, 78 % des littorales). Prévisible pour le joueur ; à revoir quand le moteur lira la valeur des terrains.
- **Les deux sites d'usine sont fixés par rôle** : le joueur a toujours la route de sortie et le meilleur site. Ce sera un choix de game design à faire avant de laisser le joueur choisir son terrain.

## Rendu Godot

Le lecteur lit maintenant les formats 3, 4 et 5 ; les cinq cartes testées se chargent sans erreur. Ajouts : sous-types industriels (l'atelier prend le dessin existant, entrepôt et dépôt sont des volumes provisoires), gare de marchandises (volume provisoire). La scène d'essai ouvre la carte officielle par défaut.
