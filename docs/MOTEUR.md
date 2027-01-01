# Motor Empire — conventions du moteur (version 0.4, portage Godot 0.5)

Ce document fixe ce qu'un portage du moteur doit respecter pour redonner les
mêmes résultats que la version Python : unités, arrondis, ordre des
opérations, commandes, format de sauvegarde et scénarios de référence.
La version Python fait foi. Aucune règle économique ne doit changer pendant le
portage.

## 1. Organisation

| Fichier | Rôle | À porter |
|---|---|---|
| `motor_empire/donnees.json` | Toutes les données d'équilibrage | Non : à lire tel quel |
| `motor_empire/data.py` | Charge `donnees.json`, expose les tables | Oui (chargeur) |
| `motor_empire/engine.py` | Physique, état du jeu, marché, comptabilité, trimestre | Oui |
| `motor_empire/fmt.py` | Mise en forme des nombres dans les textes | Selon l'interface |
| `motor_empire/ai.py` | Montclair, Adler, stratégies types | Oui |
| `motor_empire/commands.py` | Commandes du joueur, avancement d'un trimestre | Oui |
| `motor_empire/savegame.py` | Sauvegarde JSON | Oui (même format) |
| `motor_empire/scenarios.py` | Scénarios de référence et comparaison | Oui (rejeu et comparaison) |
| `motor_empire/simulation.py` | Parties automatiques d'équilibrage | Non |
| `motor_empire/terminal.py` | Interface texte | Non : remplacée par l'interface Godot |
| `reference/` | Scénarios et résultats attendus | Non : à lire tel quel |

Dépendances, sans cycle : `data` ← `engine` ← `ai` ← `commands` ← (`scenarios`, `simulation`, `terminal`).
`donnees.json` documente chaque paramètre (clés `doc` et `groupe`) ; `--set` ne le modifie que pour une exécution.
Le moteur ne fait aucune entrée-sortie. L'interface lit l'état par les
fonctions de consultation (section 6) et ne le modifie que par les commandes
(section 5).

## 2. Unités et représentation

- **Temps** : le trimestre. `t = 0` est le premier trimestre de `START_YEAR` (1950) ; année = 1950 + t // 4 ; trimestre = t % 4 + 1.
- **Durée d'une partie** : `world.end_t` trimestres (104 pour 1950–1975, 44 pour 1950–1960). `N_QUARTERS` (104) reste l'horizon de référence des tendances (exigences, attentes), quelle que soit la durée de la partie.
- **Argent** : euros constants, nombres flottants double précision, jamais arrondis dans l'état. Seul l'affichage arrondit.
- **Taux** : par trimestre (intérêt, amortissement, stockage), sauf les croissances (`growth`, `BUDGET_GROWTH`, `U_OUT_DRIFT`, `DEV_INFLATION`), annuelles et appliquées avec l'exposant `t / 4`.
- **Voitures** : masse en kg, puissance en kW (ch = kW × 1,36 à l'affichage), vitesse en km/h, consommation en L/100 km, `cda` en m².
- **Notes** : de 0 à 100 (économie, fiabilité, confort, performances, prestige, utilité).
- **Réputation** : 0 à 100. **Notoriété** : 0 à 1. **Image de marque** : prix moyen vendu rapporté au prix de référence du marché (1 = milieu de gamme).
- **Capacité d'usine** : voitures par trimestre, entier.
- **Identifiants** : un modèle est désigné par son rang dans `company.models` (jamais réordonnée, jamais purgée) ; une entreprise par son rang dans `world.companies` ; quartiers, carrosseries, moteurs, finitions et technologies par leur clé de `donnees.json`.

## 3. Arrondis

| Fonction | Règle | Emplois |
|---|---|---|
| `rnd(x)` | entier le plus proche, demi vers le haut : `floor(x + 0,5)` | objectif de production automatique, ventes manquées, ventes en mode déterministe |
| `rnd10(x)` | `rnd(x / 10) × 10` | tous les prix proposés par le jeu ou fixés par l'IA |
| `int(x)` | troncature vers zéro | capacité un jour de grève (`capacity × strike`), production quand l'usine sature (`target × scale`), extensions et réductions décidées par l'IA |
| `sround(x)` | partie normale : `int(x)` + 1 avec la probabilité de la partie fractionnaire ; mode déterministe : `rnd(x)` | ventes de chaque modèle |

Le `round()` de Python (arrondi au pair) n'est utilisé nulle part dans le moteur ;
il ne sert qu'à arrondir au centime les traces de référence.

## 4. Ordre des opérations d'un trimestre

`commands.advance(world)` enchaîne, dans cet ordre :

1. **Décisions des IA**, entreprise par entreprise dans l'ordre de `world.companies` (le joueur est en tête ; ses commandes ont déjà été appliquées). Chaque IA voit les décisions de celles qui la précèdent.
2. **`engine.run_quarter`** :
   1. Pour chaque entreprise active : ouverture des comptes du trimestre (reprise des opérations de la phase de décision), puis **production**. En production automatique, objectif = `rnd(1,25 × ventes prévues − stock)`, ou `rnd(ventes prévues − stock)` le trimestre qui précède l'arrivée d'une version modernisée. Si la somme des objectifs dépasse la capacité, chaque modèle produit `int(objectif × capacité / somme)`.
   2. **Marché**, quartier par quartier dans l'ordre de `donnees.json` : acheteurs = `buyers(t) × demand × aléa` (aléa uniforme entre 0,94 et 1,06, égal à 1 en mode déterministe) ; parts par logit emboîté par carrosserie, sommées sur les listes de marques envisagées.
   3. **Ruptures de stock** : pour un modèle dont la demande dépasse le stock, la part non servie est perdue, sauf `SPILL_RATE` qui se reporte, quartier par quartier, sur les modèles ayant du stock en excédent, au prorata de leur demande dans ce quartier. Un seul passage.
   4. **Recherche**, toutes entreprises : dépense = min(budget, reste à financer, trésorerie positive) ; une technologie est acquise quand sa progression atteint son coût (licence comprise) et que son année est atteinte. Licence versée au titulaire dans le même trimestre. Brevet accordé seulement si une seule entreprise aboutit ce trimestre-là.
   5. Pour chaque entreprise active, dans l'ordre :
      - ventes = min(`sround(demande)`, stock) ; coût des ventes au coût moyen pondéré du stock ; garanties ; stockage sur la valeur du stock restant ; amortissement du développement ; compteurs d'âge +1 ;
      - compte de résultat ; **impôt** si `t % 4 == 0` et `t > 0`, sur le résultat avant impôt des quatre trimestres précédents, pertes reportées déduites ;
      - trésorerie ; historiques ; réputation, image, notoriété ;
      - développements : un modèle dont le délai tombe à zéro entre en vente au trimestre suivant et retire celui qu'il remplace ;
      - modernisations : à l'échéance, invendus soldés à 60 % de leur coût, puis fiche et prix remplacés ;
      - capacité commandée ajoutée ; découvert converti en dette ; faillite après quatre trimestres consécutifs au-dessus de la ligne de crédit.
   6. `t` augmente de 1.
3. **`world.update_events`** : indices du nouveau trimestre (essence, demande, grève, acier) et annonces.
4. **`engine.close_books`**, si `t ≥ end_t` : opérations du dernier trimestre et impôt du dernier exercice.

Les opérations de la phase de décision (développement, extension, concession,
revente, étude) modifient la trésorerie immédiatement ; leur effet sur le
résultat est repris à l'ouverture des comptes du trimestre suivant. D'où
l'identité, vraie à la clôture : valeur = capital de départ + somme des
résultats nets.

## 5. Commandes

Une commande est un dictionnaire `{"cmd": nom, ...}` passé à
`commands.execute(world, entreprise, commande)`. La réponse contient toujours
`ok` (booléen) et `message` (texte pour le joueur, hors contrat). Une commande
refusée ne modifie rien.

| Commande | Arguments | Données renvoyées | Refusée si |
|---|---|---|---|
| `found` | `capacity` (100, 200 ou 300), `dealers` (2 quartiers) | `cash` | déjà fondée, taille inconnue, quartiers invalides |
| `design_model` | `name`, `body`, `engine`, `finish`, `price`, `options` (liste, facultatif), `immediate` (première voiture seulement) | `model`, `cost`, `replaces`, `ready_in` | configuration impossible, modèle déjà en étude, financement insuffisant |
| `modernize_model` | `model`, `restyle` (booléen), `engine`, `finish`, `options`, `price` (facultatifs) | `cost`, `ready_in` | ni restylage ni moteur, déjà deux restylages, finition changée sans restylage, injection sans nouveau moteur, travaux en cours, financement insuffisant |
| `retire` | `model` | — | modèle inconnu ou pas en vente |
| `set_price` | `model`, `price` (100 à 1 000 000) | — | modèle ou prix invalide |
| `set_production` | `model`, `auto` (booléen), `target` (si manuel) | — | modèle ou quantité invalide |
| `dealer_open` | `district` | — | déjà ouverte, trésorerie inférieure à `DEALER_OPEN` |
| `dealer_close` | `district` | — | pas de concession dans ce quartier |
| `change_capacity` | `delta` (entier non nul) | — | trésorerie insuffisante, capacité résultante inférieure à 50 |
| `set_research` | `tech` (clé ou `null`) | — | déjà maîtrisée, plus d'un an d'avance sur sa date, brevet bloquant |
| `set_rd_budget` | `amount` | — | montant invalide |
| `set_ad_budget` | `amount` | — | montant invalide |
| `borrow` | `amount` (positif : emprunt ; négatif : remboursement) | — | au-delà de la ligne de crédit, ou de la dette et de la trésorerie |
| `market_study` | `free` (fondation seulement) | `rows` : une ligne par carrosserie | trésorerie inférieure à `STUDY_COST` |

« Financement » = trésorerie + crédit disponible. Règles de gamme : une seule
voiture par carrosserie, `MAX_MODELS` au plus ; un nouveau modèle remplace
celui de même carrosserie, sinon le plus ancien si la gamme est pleine
(`engine.replaced_by`).

## 6. Consultation

Fonctions sans effet de bord que l'interface appelle pour afficher et simuler :

| Fonction | Renvoie |
|---|---|
| `make_spec(body, engine, finish, options, passive)` | fiche technique : masse, puissance, vitesse maximale, 0–100, consommation, notes, coûts |
| `scores(spec, comp, world, q_mature)` | notes perçues ce trimestre (essence, défauts de jeunesse, image) |
| `unit_cost`, `unit_margin`, `warranty_cost` | coût et marge par voiture |
| `forecast(world, comp, prices, dealers, extra, exclude, extra_q)` | ventes prévues par modèle, marge totale, parts par quartier, pour une hypothèse |
| `fixed_charges`, `break_even` | charges fixes du trimestre, point mort |
| `expected`, `segment_expected`, `segment_gaps` | attentes de l'époque et exigences du segment |
| `exclusive_techs`, `exclusives_in`, `tech_terms`, `rd_remaining` | brevets, exclusivités, coût d'accès à une technologie |
| `modernize_cost`, `commands.modernized_spec` | coût et fiche d'une modernisation avant de la commander |
| `dealer_fixed`, `wage`, `company.credit_line()`, `company.value()` | frais de concession, indice des salaires, crédit, capitaux propres |
| `scenarios.snapshot(world)` | état observable de toutes les entreprises |

Les actualités (`world.news`) sont des phrases rédigées par le moteur. Un
portage pourra les remplacer par des événements structurés ; leur texte ne
fait pas partie du contrat.

## 7. Aléa et mode déterministe

Le générateur aléatoire n'intervient qu'à trois endroits : le nombre
d'acheteurs par quartier, l'arrondi des ventes et l'événement « tensions sur
l'acier ». `World(deterministic=True)` les neutralise tous les trois.
Les générateurs de Python et de Godot ne produisent pas les mêmes suites :
**seul le mode déterministe se compare entre les deux moteurs.**

## 8. Points d'attention numériques pour le portage

- **Flottants** : tout est en double précision. En GDScript, `float` est en 64 bits ; éviter `Vector2` et les tableaux `PackedFloat32Array` pour les calculs du moteur.
- **Fonctions transcendantes** : `exp`, puissance non entière (`(1 + g) ** (t / 4)`, `w ** (1 / λ)`, `somme ** λ`) et `log10` peuvent différer au dernier bit d'une bibliothèque à l'autre. D'où la tolérance de la section 10. Le risque réel est un arrondi qui bascule (`rnd` ou `int` au voisinage d'un demi ou d'un entier), après quoi la partie diverge franchement : la comparaison trimestre par trimestre situe alors la première bascule.
- **Ordre des sommes** : toujours celui des listes (quartiers, entreprises, modèles dans l'ordre de `donnees.json` et de création). Aucune somme ne parcourt un ensemble : les concessions passent par `dealer_keys`, les technologies par l'ordre de `TECHS`.
- **Dictionnaires** : le moteur compte sur l'ordre d'insertion (c'est aussi le cas du `Dictionary` de Godot 4). Les dictionnaires indexés par un objet modèle devront l'être par identifiant.
- **Vitesse maximale** : bissection à 40 itérations fixes entre 5 et 90 m/s, à reproduire telle quelle.
- **`make_spec`** est une fonction pure mise en cache ; le cache est une optimisation, pas une règle.
- **Listes de marques envisagées** : le marché somme sur les 2ⁿ − 1 combinaisons d'entreprises, dans l'ordre croissant du masque binaire. Coût exponentiel : à réécrire au-delà de quatre constructeurs.

## 9. Sauvegarde

Fichier JSON : `{"format": "motor-empire-sauvegarde", "version": 1, "jeu": version des données, "monde": {...}}`.

- `monde` : `seed`, `deterministic`, `end_t`, `t`, indices du trimestre (`fuel`, `demand`, `eco_mult`, `steel`, `strike`, `steel_until`), `news`, `journal`, `market`, `closed`, `rng` (état du générateur), `patents` (titulaire = rang de l'entreprise), `companies`.
- Une entreprise : tous ses champs, `dealers` et `techs` en listes ordonnées, `models`.
- Un modèle : tous ses champs ; `spec` et `pending.spec` sont des recettes `[carrosserie, moteur, finition, options, acquis]` recalculées au chargement ; `replaces` est un identifiant de modèle.

Garantie vérifiée : une partie sauvegardée puis reprise se termine exactement
comme la partie d'origine. `version` doit augmenter à tout changement de
structure ; un fichier d'une autre version est refusé avec un message clair.
L'état `rng` est propre à Python : une sauvegarde Python ne se reprend pas
telle quelle sous Godot en mode aléatoire.

## 10. Scénarios de référence

`reference/scenarios.json` décrit sept scénarios déterministes ;
`reference/attendus/<nom>.json` contient leurs résultats.

| Scénario | Ce qu'il vérifie |
|---|---|
| `solo_1950_1960` | moteur seul, sans IA : 32 ordres dont 4 refusés (fondation, conception, restylage, remotorisation, recherche, concessions, usine, emprunt, production manuelle, retrait) |
| `duel_1950_1960` | les mêmes ordres face à Montclair : concurrence, brevets, licences |
| `populaire_`, `innovant_`, `generaliste_`, `premium_1950_1975` | les stratégies types contre Montclair sur 26 ans |
| `adler_montclair_1950_1975` | deux IA libres, donc tout l'optimiseur de conception |

Ordre de portage conseillé : `solo` d'abord (aucune IA nécessaire), puis
`duel`, puis les stratégies.

Une trace contient `reponses` (acceptation de chaque ordre) et `trimestres` :
pour chaque fin de trimestre et chaque entreprise, trésorerie, dette, valeur,
capacité, chiffre d'affaires, ventes, résultat, flux, réputation, notoriété,
image, concessions, technologies, recherche en cours, et pour chaque modèle
`[identifiant, nom, état, prix, ventes du trimestre, stock, ventes cumulées]`.

Comparaison : entiers, textes et booléens à l'identique ; flottants à
0,01 € près ou à 10⁻⁹ en valeur relative ; les `message` sont ignorés.

    python jouer.py --scenarios              rejoue et compare
    python jouer.py --exporter-references    régénère après un changement de règles assumé

## 11. Vérifications faites sur la version Python

- Le paquet reproduit au bit près les résultats du fichier unique d'avant découpage (sept parties témoins).
- Les sept scénarios sont identiques d'une exécution à l'autre, quel que soit `PYTHONHASHSEED`.
- Sauvegarde puis reprise au 37ᵉ trimestre : fin de partie identique, en mode aléatoire comme en mode déterministe.
- Identité comptable exacte à la clôture pour toutes les entreprises.


## 12. Portage Godot (version 0.5)

Le portage vit dans `moteur/` du projet Godot ; il lit le même `donnees.json`.

| Python | GDScript |
|---|---|
| `data.py` | `D.gd` (paramètres en variables statiques, tables en objets) |
| `engine.py` | `types.gd` (Spec, Model, Company, World) et `moteur.gd` |
| `ai.py` | `ia.gd` |
| `commands.py` | `commandes.gd` |
| `savegame.py` | `sauvegarde.gd` (même format ; état du hasard propre à Godot) |
| `scenarios.py` | `scenarios.gd` |

Points traités pour garder les mêmes résultats :

- **Sommes** : `sum()` de Python 3.12+ compense les erreurs d'arrondi (algorithme de Neumaier).
  `D.psum` reproduit exactement ce calcul ; les boucles `+=` restent des boucles `+=`.
- **Divisions** : en GDScript, entier / entier tronque. Toute division de Python (`t / 4`,
  `cap / want`...) est écrite avec un décimal (`t / 4.0`, `float(cap) / want`).
- **JSON** : Godot lit tous les nombres comme des décimaux ; les paramètres entiers sont
  reconvertis au chargement, et les commandes acceptent un décimal entier là où Python
  attend un entier.
- **Ordre** : les dictionnaires de Godot gardent l'ordre d'insertion ; les ensembles Python
  (concessions, technologies) sont des tableaux, toujours parcourus dans l'ordre canonique.
  Tris stables reproduits (`D.sort_desc_stable`), `min`/`max` gardent le premier élément.
- **`log10`** n'existe pas en GDScript : `log(x) / log(10)`, qui peut différer au dernier bit,
  sans effet constaté sur les scénarios.
- **`None`** : `q_style = -1` remplace `None` dans `utility_base` ; la clé d'un modèle
  hypothétique est la chaîne `"x0"`.

Vérifié : les sept scénarios concordent, trimestre par trimestre
(`godot --headless --path . --script res://tests/verifier.gd`).

## 13. Règles 0.7 : trois constructeurs et emplacements (17 décembre 2026)

Le moteur Godot devient la référence. Le monde porte un champ `regles` :

- **"0.6"** : règles historiques. Une concession vaut un quartier (portée 100 % dans son quartier, 10 % ailleurs), Montclair seul face au joueur. Les sept scénarios issus du moteur Python tournent ainsi et restent **identiques à l'octet** (`tests/verifier.gd`).
- **"0.7"** (parties du jeu) : chaque concession occupe un **terrain** de la carte officielle (`Company.lots`, quartier → id). Montclair (populaire) et Adler (prestige, `rd_share` 0,07) s'installent avant le joueur ; le joueur automatique s'appelle alors Minerva.

Un terrain (`D.Lot`, calculé au chargement depuis `ville/cartes/officielle.json`) a :

- **une portée** par quartier : dans le sien, de `LOT_OWN_MIN` (0,85, valeur 1,2) à 100 % (valeur 2,4) ; dans un autre, `LOT_SPILL` × valeur / 2 à un îlot de distance, jusqu'à zéro à 1 + `LOT_SPILL_RANGE` îlots ; le centre-ville atteint en plus chaque quartier à `LOT_CENTRE_SPILL` × valeur / 2 ; plafond `LOT_SPILL_MAX`. La couverture d'une entreprise dans un quartier est sa notoriété × la meilleure portée parmi ses concessions (au moins `COV_NO_DEALER`) ;
- **un prix** : `DEALER_OPEN` × valeur / `LOT_COST_REF`, arrondi au millier. À la fondation, le supplément au-delà de `DEALER_OPEN` se paie ;
- **une vitrine** (face à la mairie ou à la mer) : +`LOT_VITRINE` de notoriété visée.

Commandes : `found` accepte `lots` (quartier → id) et `dealer_open` accepte `lot` ; sans terrain, le meilleur terrain libre du quartier. Un terrain occupé, d'un autre quartier ou inconnu est refusé. Une seule concession par quartier et par entreprise. Les terrains d'une entreprise en faillite redeviennent libres.

IA : à la fondation, chaque quartier candidat est évalué avec son meilleur terrain libre, puis le terrain est choisi pour la première voiture (supplément étalé sur 20 trimestres) ; ensuite, au plus une ouverture par an, sur le couple quartier-terrain qui rapporte le plus une fois le terrain payé.

Scénarios 0.7 (`"regles": "0.7"` dans `reference/scenarios.json`) : `trio_1950_1960`, `populaire_trio_1950_1975`, `ia_trio_1950_1975`. Leurs résultats attendus sont écrits par `tests/generer_attendus.gd` (les scénarios 0.6 ne sont jamais réécrits). `tests/diag_07.gd` résume terrains et parties année par année.

Sauvegarde : `monde.regles` et `lots` par entreprise ; une sauvegarde sans `regles` est en 0.6, et le jeu la convertit en 0.7 au chargement (chaque concession reprend son terrain ou le meilleur libre).

Correction 0.7a2 (audit GPT) : à la fondation d'une IA, le terrain réservé pendant le choix du quartier était exclu des terrains candidats ; quand c'était le dernier libre, la concession restait sans terrain (« concession fantôme » de Minerva dans le quartier bourgeois du scénario ia_trio) et touchait tout son quartier. Le terrain réservé est maintenant candidat, une concession sans terrain est retirée, et `tests/verifier.gd` contrôle à chaque trimestre des scénarios 0.7 qu'une concession a un terrain et qu'un terrain n'a qu'une concession. Les attendus des trois scénarios 0.7 ont été réécrits.


## 14. Équilibrage 0.7a4 (17 décembre 2026)

Banc : `tests/equilibrage.gd -- graines fin règles coût_rivaux coût_joueur` joue l'IA libre et les quatre stratégies types face à Montclair et Adler, graines aléatoires.

- Constat (1950–1960, 15 parties) : à règles égales, le joueur automatique finit toujours dernier (rang moyen 3,0) ; c'était déjà le cas face à Montclair seul en 0.6 (Montclair premier dans 12 parties sur 15). Le volume populaire de Montclair et la niche de prestige d'Adler sont les deux stratégies gagnantes du moteur.
- Un handicap de coût des concurrents (+10 %) rend la partie gagnable mais tue Montclair dans 4 parties sur 10 d'ici 1975 (guerre des prix du marché populaire). Retenu à la place : **un avantage de coût du joueur**, `Company.cost_mult`, réglé par la **difficulté** (`donnees.json`, « difficultes ») : facile 0,88, normal 0,93, difficile 1,00. Mesures 1950–1960 : joueur automatique premier dans 6/15, 3/15 et 0/15 parties ; rang moyen 1,80, 2,33 et 3,00. En 1975 (normal, 10 parties) : rang moyen 2,0, aucune faillite.
- IA, règles 0.7 seulement : **repli** d'une entreprise en pertes sur trois trimestres et endettée au-delà de 70 % de sa ligne de crédit (fermeture de la concession la plus coûteuse, au plus une par an ; réduction d'une usine sous-employée).
- `cost_mult` vaut 1 par défaut (multiplication exacte) : les sept scénarios 0.6 sont inchangés. Les trois scénarios 0.7 jouent en « difficile » (coût du joueur 1,00) ; leurs attendus ont été réécrits.

## 15. Corrections 0.7a6 (audit GPT de la 0.7a5, 17 décembre 2026)

- **Étude de marché** (`commandes.gd`, `market_study`) : chaque ligne donne deux recettes, chacune avec SA marge. La recette affichée et appliquée (`engine`, `finish`, `options`, `price`, `replaces`, `gain_here`) est optimisée pour les concessions actuelles (`reseau` = "local") ; `projet_tous` donne la recette et le gain pour des concessions dans tous les quartiers (`gain_everywhere`). Avant, la recette « tous quartiers » était affichée avec le gain de la recette locale (52 lignes sur 75 surestimées). La conception vient de l'optimiseur de l'IA (grille de prix grossière) ; son prix est ensuite affiné par `E.best_price` (pas de 2 % du coût de revient, la recherche du bouton « Proposer le prix le plus rentable » de l'écran Conception) et le gain recalculé à ce prix sur le réseau considéré. `tests/test_etude.gd` recalcule chaque gain par `E.forecast` sur son réseau et vérifie que le prix conseillé est celui que propose l'écran Conception : écart nul sur les 75 lignes (15 couples × 5 carrosseries).
- **Réparation des sauvegardes 0.7** (`E.repair_lots`, appelée par `Jeu.charger` après la migration 0.6) : une partie valide n'est pas touchée ; une concession sans terrain valide (inconnu, d'un autre quartier, déjà pris) reçoit le meilleur terrain libre de son quartier sans frais ; sans terrain libre, elle est fermée comme une fermeture ordinaire (sa part de valeur comptable sort en cession). Chaque réparation est inscrite au journal. `tests/test_reparation_07.gd`.
- **Repli de l'IA** : une entreprise en difficulté (`_en_difficulte` : pertes cumulées sur trois trimestres et dette au-delà de 70 % de la ligne) n'ouvre plus de concession ni n'agrandit son usine ; `_survive` renvoie l'état de repli. Scénario forcé `tests/test_repli.gd` (règle seule, puis décision complète, puis un an de difficulté) ; la branche de fermeture est exercée avec des frais de concession alourdis.
- `tests/lancer_tests.sh` exécute toutes les vérifications avec un délai et un dossier de données isolé ; un test qui rencontre une erreur de script (et ne s'arrête donc pas) est coupé et compté en échec.
- Les sept scénarios 0.6 et les trois scénarios 0.7 sont inchangés par ces corrections.

## 16. Règles 0.8 : offres ponctuelles (17 décembre 2026)

> La 0.8a8 a revu plusieurs de ces règles (match de presse, grève, flotte, transfert, outillage, terrain, fin de partie) : la **section 17** fait foi là où elle contredit celle-ci, et les valeurs de scénarios citées ici sont celles de l'époque.

Objectif : des décisions qui arrivent d'elles-mêmes, avec un vrai revers, au lieu de trimestres où il n'y a rien à faire. Activées quand `World.offres_actives()` (règles ni "0.6" ni "0.7") ; les nouvelles parties sont en "0.8" et `Jeu.charger` passe les sauvegardes 0.7 en 0.8 (offres dès le trimestre suivant). Paramètres : `donnees.json`, « offres ».

**Naissance** (`moteur/offres.gd`, `fin_de_trimestre`, appelé par `C.advance` après `update_events`, donc une fois le trimestre calculé et `world.t` avancé) : les offres échues disparaissent (nouvelle au joueur), puis chaque entreprise active peut en recevoir une si sa situation la justifie : usine et modèles en vente, pas de dépassement de ligne, aucune offre en attente, `pause` (3) trimestres depuis la précédente et `pause_type` (8) pour le même type ; parmi les types possibles, une offre est faite avec la probabilité `chance` (0,5). Le tirage a son propre générateur, semé par (graine, trimestre, entreprise) : la suite aléatoire du monde n'est pas touchée. Une offre porte `t` (le trimestre qui s'ouvre) et `expire` = t + 1 : on peut y répondre pendant deux trimestres (`O.tours_restants`), sinon elle expire.

**Commande de flotte** (`qui` : le maire pour la commune, sinon la directrice commerciale) : pour une carrosserie utilitaire, berline ou break déjà en vente depuis deux trimestres et vendue à au moins 15 exemplaires le dernier trimestre, sans autre commande en cours. Quantité : 30 % des ventes du trimestre × 3, arrondie à 5, entre 20 et 150. Prix : prix net de commission × 0,82 à 0,92 (remise de flotte), arrondi à 10 €. Livraison en 3 trimestres par le modèle actif le plus récent de la carrosserie (`E.fleet_model`) : `E.fleet_due` = reste / trimestres restants, arrondi au-dessus ; en production automatique l'objectif l'inclut. `E.deliver_fleets` prend les voitures dans le stock juste après la production, avant le marché (elles ne sont plus en vente) ; chiffre d'affaires sans commission, coût au prix moyen du stock, garantie ; `m.last["flotte"]`. À l'échéance, pénalité de 15 % du prix par voiture manquante, plafonnée à 10 % du contrat.

**Prêt d'agrandissement** (le banquier) : usine à 95 % ou plus, au moins max(20, 10 % de la production) clients perdus, aucun prêt ni agrandissement en cours, trésorerie inférieure au montant + 300 000 €. Places : 25 % de la capacité (au moins 50), au prix `CAPEX_UNIT`. Accepté : `E.buy_capacity`, la somme entre en trésorerie, et le prêt (1 % par trimestre au lieu de 1,5 % pour le découvert) est remboursé en 12 trimestres à capital constant par `E.loan_payments` (intérêts dans la ligne des intérêts, capital en sortie de trésorerie). `Company.value()` retranche le capital restant dû : accepter ne change pas la valeur.

**Modernisation de l'outillage** (le directeur d'usine) : usine à 85 % ou plus deux trimestres de suite (`offres_mem["util_1"]`), trois fois au plus. Coût : capacité × 1 200 € × indice des salaires, arrondi à 10 000 €, payable si la trésorerie et le crédit disponible suffisent. Accepté : la dépense passe de la trésorerie à la valeur de l'usine (investissement amorti avec elle), et `Company.outillage` × 0,96 multiplie le coût de revient (`E.unit_cost`).

**IA** (`IA.answer_offers`, au début de `ai_decide`) : flotte si la marge dépasse 5 % du prix et l'usine tourne à moins de 92 % ; prêt sauf en difficulté ; modernisation si elle se rembourse en 12 trimestres au plus et que la trésorerie dépasse le coût de 300 000 €. Compteurs `ai_mem["offres_<type>_oui|non"]`. Une offre déclinée n'est pas reproposée à un concurrent.

**Commandes** : `offer_accept` et `offer_decline` (`offer` = identifiant) ; message de `O.confirmation`. **Sauvegarde** : `contrats`, `prets`, `outillage`, `outillage_n`, `offres_mem` par entreprise ; `offres` et `offre_seq` dans le monde.

**Interface** : le rapport du trimestre montre chaque offre en attente (personnage, chiffres, revers, Accepter / Décliner) ; le panneau « À décider / Échéances » (`Jeu.echeances`) liste offres, livraisons de flotte, lancements, modernisations de modèles, recherche et prêts ; le bouton « Décision ▶| » joue jusqu'à 12 trimestres et s'arrête au premier rapport important. `Jeu.raison` renvoie « offre » pour une offre nouvelle ou à son dernier délai et « flotte » pour une commande échue avec pénalité.

**Neutralité** : sans offre acceptée, tous les nouveaux termes valent 0 et les multiplicateurs 1 ; les sept scénarios 0.6 et les trois scénarios 0.7 restent identiques. Nouveaux scénarios 0.8 : `trio_offres_1950_1960` (le joueur scripté accepte tout : 4 commandes de flotte et 3 modernisations, Minerva à 6,91 M€ fin 1960), `trio_refus_1950_1960` (il refuse tout : 6,09 M€) et `ia_trio_offres_1950_1975`. `tests/test_offres.gd` : 23 contrôles (apparition, valeur inchangée à l'acceptation, livraisons, pénalité plafonnée, échéancier, expiration, unicité, IA, reprise). `tests/diag_offres_banc.gd` mesure ce que chaque famille rapporte, ou retire une famille.

**Réglage et mesures** (banc, 15 parties par stratégie, 1950–1960, difficulté normale) : un premier jet payait les flottes 92 à 99 % du prix net, presque autant qu'une vente en concession : décliner n'était presque jamais juste. Remise portée à 8–18 % et quantité à 30 % des ventes. Résultat : joueur automatique premier dans 22 parties sur 75 (11 en règles 0.7), rang moyen 2,13 (2,40). L'écart vient surtout des flottes, et moins de leur marge que de leur effet sur la croissance : en remplissant l'usine, elles déclenchent plus tôt les agrandissements de l'IA (stratégie Innovant : 0 puis 8 victoires sur 15). À titre de comparaison, un avantage de coût réduit à 5 % (0,95 au lieu de 0,93) ramène le joueur automatique à 11 victoires sur 75, mais au rang moyen 2,65 : les parties entre IA divergent vite et le banc ne suffit pas à trancher. La difficulté n'est donc pas retouchée avant une vraie session de jeu.

**Compléments 0.8a2 à 0.8a7** (nuit du 17 au 18 décembre) :
- Une commande de flotte n'est proposée que si elle peut être livrée avant la fin de la partie, même acceptée au second trimestre ; une IA n'accepte une modernisation que si elle se rembourse avant la fin, et une commande de flotte que si elle ne dépasse pas une fois et demie sa capacité trimestrielle.
- `O.impossible` donne la raison d'un refus ; l'interface l'affiche à côté du bouton Accepter grisé. Retirer un modèle qui livre une flotte affiche qui prend le relais, ou la pénalité à venir.
- **Commande déclinée ou sans réponse** (`O._transmettre`) : elle passe au concurrent qui a vendu le plus de voitures de cette carrosserie au dernier trimestre et peut la prendre (aucune commande en cours, aucune offre en attente, pas de dépassement de ligne). Même client, même quantité, même remise (`remise`, gardée dans l'offre) appliquée au prix de son modèle ; chacun ne la voit qu'une fois (`de` : ceux qui l'ont déclinée). Une IA qui la reçoit répond à sa décision suivante ; le joueur, qui ne la reçoit que d'une IA pendant le calcul d'un trimestre, a ses deux trimestres à partir du suivant, avec une nouvelle « Offre à étudier ». Quand une IA accepte une commande que le joueur a laissée passer, le joueur l'apprend (« … confie à Adler sa commande de 95 breaks »). Dans le scénario `trio_refus_1950_1960`, trois des quatre commandes refusées par Minerva sont ensuite proposées à Adler.
- **Revendication du personnel** (`qui` : le délégué du personnel ; « revendication » dans `donnees.json`) : proposée quand l'usine tourne à 80 % au moins, que les quatre derniers résultats trimestriels font un bénéfice, hors mouvement national (`world.strike` < 1) et pas dans les 8 trimestres qui suivent une grève de l'usine. Prime : capacité × 180 € × indice des salaires, arrondie à 5 000 €, au moins 10 000 €. Acceptée : `E.book(c, "prime", …)`, la prime entre dans les frais du trimestre qui se joue (`last["prime"]`, ligne « Prime exceptionnelle au personnel ») et sort de la trésorerie avec eux. Refusée ou expirée : tirage propre à l'offre (graine, trimestre, entreprise, identifiant), grève avec la probabilité 0,35 : `Company.greve_t` = le trimestre qui se joue, et `produce` réduit la capacité de 40 % ce trimestre-là (en plus d'un éventuel mouvement national). Nouvelle « Grève dans vos ateliers » (raison d'interruption « grève ») ou « Grève chez Montclair ». La carte montre la marge perdue en cas de grève au rythme du dernier trimestre (la part de la production qui dépasse les 60 % de capacité restants, appliquée à la marge brute) et le coût moyen d'un refus (35 % de cette perte) ; une IA paie si la prime ne dépasse pas ce coût moyen et qu'il lui reste 300 000 € de trésorerie. `greve_t` vaut -1 par défaut et la prime n'existe dans les comptes que si elle a été versée : les règles 0.6 et 0.7 ne changent pas.
- **Terrain à prix d'ami** (`qui` : le maire ; « terrain » dans `donnees.json`) : à partir de 1951, pour une entreprise qui vend déjà une voiture, le maire propose, parmi les quartiers où elle n'a pas de concession, le meilleur terrain libre de celui dont la prévision (`E.dealer_forecast`, la même que l'écran Ville : clients en plus, plafonnés par l'usine, marge après les frais de la concession) rapporte le plus une fois le terrain payé sur 20 trimestres, à condition qu'elle dégage une marge ; prix demandé : 60 % du prix du terrain, arrondi au millier, avec 100 000 € de trésorerie en plus. Acceptée : `E.open_dealer` sur ce terrain à ce prix (la valeur ne bouge pas : la dépense devient valeur des concessions). Impossible si le terrain a été pris entre-temps ou si l'entreprise s'est installée dans le quartier. Une IA n'accepte que l'emplacement qu'elle aurait pris d'elle-même au prix normal, avec ses critères et à son rythme d'ouverture (`_terrain_au_prix_normal`) : sans cette règle, Montclair prenait une cinquième concession en 1953 et finissait 1975 à 44 M€ au lieu de 30. Pour le joueur, c'est une occasion d'aller plus vite, au prix de frais fixes de plus. `O._proposer` tire maintenant sa chance avant d'évaluer les types possibles (la prévision des terrains coûte cher) ; les tirages restent les mêmes.
- **Match de presse** (journal alors nommé « Le Moniteur Automobile », renommé en 0.8a8 ; `qui` : la journaliste ; « essai » dans `donnees.json`) : le plus récent des modèles de l'entreprise en vente depuis 1 à 12 trimestres, contre le modèle le plus récent d'un concurrent dans la même carrosserie. Accepté : la rédaction note chaque voiture comme les acheteurs, `O.note_essai` = utilité de base (qualités, réputation, âge, exclusivités, sécurité) moins β × prix / budget, en moyenne sur les quartiers pondérée par leurs acheteurs ; le vainqueur gagne 5 points de réputation, le vaincu (l'entreprise qui a accepté) en perd 5. Seule l'entreprise qui accepte est touchée ; la réputation revient ensuite vers sa cible (fiabilité) à 10 % par trimestre. Décliner ne change rien. Le joueur ne voit pas les notes : il juge d'après le catalogue ; une IA connaît ses voitures et n'accepte que si elle gagne. Dans `trio_offres_1950_1960`, le joueur scripté qui accepte tout perd deux matchs et en gagne un.
- **Transfert de technologie** (`qui` : l'ingénieur en chef ; « transfert » dans `donnees.json`) : à partir de 1952, sur la technologie en cours de recherche, sans brevet déposé, accessible et de l'année, quand il reste au moins 30 % de son coût à financer. Prix : 150 % de ce qui reste, arrondi à 5 000 €. Accepté : `rd_progress` est porté au coût, la technologie est acquise au calcul du trimestre comme une recherche ordinaire (brevet compris si l'entreprise est la première) et le prix entre dans les frais du trimestre (`last["transfert"]`, ligne « Savoir-faire acheté »). La carte nomme les concurrents qui cherchent la même technologie et sont au moins aussi avancés (`rivaux`). Une IA n'accepte que dans ce cas, avec 600 000 € de trésorerie en plus du prix. Premier réglage (125 %, dès 1950, IA dès qu'un concurrent cherchait la même chose) : les IA s'achetaient leurs premières technologies en 1950 et le joueur scripté qui refuse tout tombait de 6,1 à 2,4 M€ en 1960.
- Banc après ces compléments (mêmes réglages) : avec six familles, joueur automatique premier dans 20 parties sur 75, rang moyen 2,11 ; avec la septième (transfert de technologie), 9 parties sur 75, rang moyen 2,13 : les IA, Montclair surtout, gagnent des courses au brevet qu'elles perdaient (Montclair premier dans 51 parties, contre 40). Pour mémoire, 0.8a1 : 22 et 2,13 ; règles 0.7 : 11 et 2,40. Au total, les offres ne rendent pas la partie plus facile pour le joueur automatique ; à vérifier par une vraie session. Réponses aux revendications : la stratégie Généraliste paie 34 fois sur 43, Montclair (marges serrées) 20 fois sur 44, Adler (marges de luxe) à chaque fois ; la décision dépend bien des marges de chacun.
- `tests/test_offres_ui.gd` (avec affichage) parcourt l'interface des offres clic par clic ; `tests/lancer_tests.sh` compte aussi comme un échec tout test dont le journal contient une erreur de script.

## 17. Corrections de la 0.8a8 après les audits de la 0.8a7 (18 décembre 2026)

Deux audits indépendants de la 0.8a7 (GPT ; Claude Fable, `AUDIT_FABLE_Motor_Empire_0.8a7.md`) ont montré que tout accepter faisait mieux que choisir, et relevé des failles. Les règles 0.6 et 0.7 ne changent pas (dix scénarios identiques) ; les trois scénarios 0.8 sont régénérés. Chaque correction a son contrôle dans `tests/test_corrections_08a8.gd`.

**Match de presse.** À la création de l'offre, la rédaction note les deux voitures (`O.note_essai`) aux prix du trimestre écoulé ; notes et prix sont figés dans l'offre (`note`, `note_rival`, `prix`, `rival_prix`). La chance de gagner est `proba` = 1 / (1 + exp(−(note − note adverse) / ecart)), bornée à 5–95 %, avec « ecart » = 1,0 (sur 62 matchs mesurés : 11 favoris, 23 serrés, 28 outsiders). Le verdict est tiré à l'acceptation par un générateur semé par (graine, identifiant de l'offre, entreprise) : un prix changé après coup, une réponse plus tardive ou une partie rechargée ne le changent pas. Le joueur voit le pronostic (favori ≥ 65 %, outsider ≤ 35 %, sinon serré) et les critères ; l'IA décide sur le même pronostic (acceptation à 60 % au moins) et ne connaît plus les notes. L'adversaire est la voiture de même carrosserie la plus vendue chez les concurrents. Le catalogue montre confort, fiabilité et économie des voitures concurrentes. Journal renommé « L'Écho de l'Automobile » (`offres.essai.journal`) : « Le Moniteur Automobile » est un magazine belge en activité.

**Revendication et grève.** Une grève ôte 40 % de la capacité et bloque 40 % du stock d'ouverture pendant le trimestre (`produce` le retire, `run_quarter` le rend après les ventes : aucune voiture ne disparaît). La carte estime les ventes manquées avec le stock et le rythme du moment : ce qui peut sortir = 60 % du stock + min(production du dernier trimestre, 60 % de la capacité), contre les ventes du dernier trimestre ; perte = part manquée × marge brute. Mesure sur 11 situations d'usine chargée : 137 k€ annoncés pour 136 k€ réels. Le tirage de la grève est semé par la date de création de l'offre, pas par celle de la réponse. Le taux d'utilisation d'un trimestre de grève est calculé sur la capacité normale.

**Flotte.** Le contrat garde le nom du modèle qui livre et la marge réalisée ; un successeur de même carrosserie qui sort pendant la commande livre le reste au prix convenu : `O.chiffres` le prévoit (`successeur`, `n_successeur`, `marge_successeur`, total recalculé), l'écran Conception et la carte l'annoncent, une nouvelle signale la relève, et la fin de commande donne la marge réalisée. Une commande transmise ne dépasse jamais le prix de l'offre d'origine (`prix_ref`). Le client est tiré par un générateur propre (il était lié au tirage qui choisit la famille).

**Transfert.** La technologie est acquise à l'acceptation (`E.grant_tech` : mêmes effets que l'aboutissement d'un programme, brevet compris si personne ne l'a déposé) ; suspendre ou changer de programme ensuite n'y change rien. Le prix reste payé avec les frais du trimestre.

**Outillage.** Le gain ne vaut que pour les places modernisées : `Company.outillage_eff()` = 1 − (1 − outillage) × min(1, outillage_cap / capacité), utilisé par `unit_cost` (vaut exactement 1 sans modernisation). Après un agrandissement, le directeur propose une « extension » aux places ajoutées (même prix par place et par modernisation), avant toute nouvelle modernisation.

**Terrain.** Remise ramenée à 20 % (80 % du prix). La ville propose le quartier qu'elle veut animer, tiré au sort parmi ceux où l'entreprise n'a pas de concession, et non plus le meilleur pour elle : la prévision de la carte peut être mauvaise, et décliner est alors le bon choix. L'IA juge au prix demandé avec ses critères habituels (`_terrain_rentable`).

**Fin de partie.** Aucune offre ne naît quand il ne reste pas deux trimestres pour répondre ; prêt, outillage, terrain et transfert ne sont plus proposés dans la dernière année.

**Divers.** Deux voitures d'une même maison ne peuvent plus porter le même nom (règles 0.8). `sauvegarde.gd` contrôle la forme d'une sauvegarde avant de la reconstruire (`_defaut`) et écrit dans un fichier temporaire relu avant de remplacer l'ancien, gardé en `.bak`. Le flux de trésorerie compte le capital des prêts. Le rapport distingue les ventes aux flottes ; le bandeau affiche « Dette et prêts ». L'écran Finances tient dans 1920 × 1080 (tableau de l'étude à largeurs fixes). `tests/lancer_tests.sh` se rabat sur `--headless` sans écran ni xvfb.

**Prime.** `prime_place` passe de 180 à 100 € par place d'usine : sur 31 cartes relevées, le coût moyen d'un refus valait en médiane la moitié de la prime, et payer n'était le bon choix que dans 16 % des cas.

**Carte du maire.** Elle précise que la prévision vaut pour les voitures et la notoriété du jour.

**Scénarios 0.8.** `trio_refus_1950_1960` reçoit un ordre de plus (`ordres_plus` dans `reference/scenarios.json`, ajouté à la liste commune pour ce seul scénario) : l'agrandissement du T3 1955, refusé faute de trésorerie, est redemandé au T1 1956. Sans lui, le joueur scripté restait à 150 voitures par trimestre avec trois modèles et quatre concessions, et finissait à 1,21 M€. Valeurs de fin : `trio_offres` Minerva 6,37 M€, Montclair 9,39, Adler 7,11 ; `trio_refus` 5,43 / 9,50 / 7,24 (règles 0.7 : 6,09 / 8,91 / 6,87) ; `ia_trio_offres_1950_1975` 20,77 / 29,70 / 22,40 (règles 0.7 : 16,81 / 31,41 / 25,03).

**Mesures** (`tests/diag_politiques.gd`, 50 parties 1950–1960 par politique, difficulté normale) : suivre les cartes 6,56 M€ ; IA du jeu 6,35 ; hasard 5,80 ; tout refuser 5,58 ; tout accepter 5,53 (0.8a7 : 6,79 ; 6,25 ; 6,29 ; 5,61 ; 6,78). Le détail par famille est dans `docs/NOTES_0.8.md`. Options du banc : `politiques=` (dont `carte:<famille>`), `detail=1`, `trace=<famille>`.

## 18. Réglages de la 0.8a9 (18 décembre 2026)

Les règles 0.6 et 0.7 ne changent pas (dix scénarios identiques). Paramètres dans `donnees.json` (`offres.outillage`, `offres.pret`), version des données « 0.8a9 ».

**Chantier d'outillage.** La modernisation était bonne dès qu'on pouvait la payer. Elle a maintenant un revers : le chantier immobilise `chantier` = 25 % de l'usine jusqu'à la fin du trimestre de l'acceptation (une extension : au prorata des places équipées). `Company.chantier_t` et `chantier_part` (sauvegardés) ; `produce` réduit la capacité comme pour une grève, sans bloquer le stock. La carte chiffre les ventes manquées avec `O.ventes_manquees` (la fonction de la grève, sans stock bloqué) et les ajoute à la dépense dans le délai de remboursement (`retour` = (coût + perte) / économie) ; l'IA garde sa règle (retour en 12 trimestres au plus), qui en tient donc compte. Mesure (`test_corrections_08a8.gd`, 7 usines chargées) : 121 k€ annoncés pour 89 k€ réels (la carte surestime d'un tiers : le stock et la production automatique amortissent mieux que le calcul du dernier trimestre). Le taux d'utilisation du trimestre est compté sur la capacité normale, ce qui retarde l'offre suivante.

**Outillage : une dépense, plus un investissement.** Jusqu'à la 0.8a8, la modernisation passait par `capex` et s'ajoutait à `factory_book` : elle ne coûtait à la valeur de l'entreprise que son amortissement (2,5 % par trimestre), d'où une offre toujours bonne. Elle est maintenant inscrite aux frais du trimestre (`spend["outillage"]` → `last["outillage"]`, ligne « Modernisation de l'outillage » de l'écran Finances), payée avec eux comme le savoir-faire, et déduite du résultat imposable. Le délai de remboursement de la carte dit donc vrai pour la valeur : coût et chantier contre l'économie par trimestre, et la carte rappelle le nombre de trimestres restants. Règle de l'IA (et du joueur attentif du banc) : accepter si la dépense se rembourse dans la première moitié du temps qui reste (au plus 20 trimestres pour l'IA). Sur 10 parties où la réponse change, les modernisations des premières années (remboursées en 13 trimestres, 38 à jouer) rapportent de 0,3 à 2,5 M€ ; celles des dernières années (remboursement de 12 à 28 trimestres pour 12 à 27 à jouer) coûtent jusqu'à 0,6 M€.

**Prêt du banquier.** Seuils sortis du code : usine à 90 % au moins (`util`, au lieu de 95 %), au moins max(10, 5 % de la production) clients perdus (`manque_mini`, `manque_part`, au lieu de max(20, 10 %)), trésorerie inférieure au montant + 600 000 € (`tresorerie`, au lieu de 300 000).

**Carte du maire : prévision à terme.** La prévision du jour (`E.dealer_forecast`) garde la notoriété fixe, alors que chaque concession en vise 5 points de plus (`E.AW_PAR_CONCESSION`, nommée pour l'occasion sans changer le calcul ; davantage sur un terrain en vitrine). `O._terrain_a_terme` refait la prévision avec cette notoriété acquise, dans tous les quartiers, et la carte l'affiche (« À terme… »). C'est ce qui manquait au cas de GPT (profil Innovant, graine 1125, T2 1952) : −2 k€ par trimestre aujourd'hui, +16 k€ à terme. `dealer_forecast` n'est pas modifiée (l'IA et l'écran Ville s'en servent ; la changer aurait déplacé les scénarios 0.7).

## 19. Corrections de la 0.8a10 après l'audit de l'APK 0.8a9 (18 décembre 2026)

Audit de GPT sur l'APK (scripts `usine9`, `controle9`, `flotte8`). Les treize scénarios de référence restent identiques, y compris les trois scénarios 0.8 : aucun de ces cas ne s'y présente. Contrôles dans `tests/test_corrections_08a8.gd` (section « Audit 0.8a9 »).

**Devis d'outillage périmé.** Un devis établi pour 200 places, accepté après deux agrandissements, équipait 400 places pour le prix de 200. Le devis retient maintenant ses places (`o["places"]`) ; à l'acceptation, `O._outillage_cap_apres` couvre ces places et pas plus que l'usine (une extension ajoute les siennes à celles déjà équipées). Les places ajoutées entre-temps restent à équiper, et le directeur le propose ensuite. La carte calcule l'économie avec cette couverture (`O._outillage_eff_apres`) et prévient quand le devis porte sur moins de places que l'usine n'en compte. Devis sauvegardés avant la 0.8a10 (sans « places ») : toute l'usine, comme alors.

**Grève après la fin.** Une revendication proposée au T3 1960, laissée sans réponse, expirait après le dernier trimestre et sa grève tombait en T1 1961, partie finie. Plus de revendication quand `world.t + 2 >= world.end_t` (même logique que les investissements de fin de partie).

**Ventes aux flottes.** Le moteur compte les voitures livrées aux flottes par entreprise pendant les livraisons (`last["fleet_units"]`, à côté de `units`, les ventes en concession, qui servent seules à l'image de marque). Le rapport, la notification abrégée et les ventes des concurrents additionnent les deux ; les livraisons d'un modèle retiré dans le trimestre ne sont plus perdues.

**Sauvegardes.** `_defaut` contrôle les champs indispensables de chaque type d'offre (`SV.CHAMPS_OFFRE`) : une offre de presse sans « rival » est refusée au lieu de faire échouer la carte. Si le dernier renommage échoue, l'ancienne sauvegarde est remise en place. Au chargement, une sauvegarde absente, illisible ou abîmée cède la place à la précédente (`.bak`) si elle est bonne, avec un message au joueur et au journal.

## 20. Corrections de la 0.8a13 après l'audit de l'APK 0.8a12 (18 décembre 2026)

Aucune règle ne change ; les treize scénarios de référence sont identiques.

- `commandes.gd`, `offer_answer` : pour un devis d'outillage, les chiffres de la carte (`O.chiffres`) sont lus
  **avant** l'acceptation et passés à `O.confirmation(world, o, oui, avant)`. Le message donne la baisse réelle sur
  l'ensemble de l'usine (`baisse`) et, si le devis ne couvre pas toute l'usine, « sur N des M places ».
- `sauvegarde.gd` : un devis d'outillage sans `places` (avant la 0.8a10) reçoit à la reprise la capacité de l'usine
  du moment ; `CHAMPS_OFFRE["essai"]` exige aussi `qui` et `rival_prix`, que lit la carte.
- Hors moteur (`jeu/jeu.gd`) : `_clore_concessions()` arrête à la clôture de chaque trimestre ce que chaque
  concession a vendu (`bilans`, sauvegardé avec l'interface) ; `ventes_concession()` lit ce bilan, répond
  `nouvelle` pour une concession ouverte depuis, et ne recalcule d'après le réseau du jour (`estimation`) que pour
  une sauvegarde sans bilan. `marge_detail()` : marge d'une voiture vendue en concession, flottes exclues.
  `sauvegarde_existe()` est vrai aussi quand seule la copie `.bak` reste.
- Couleur, emblème et lignes de carrosserie (`teinte`, `embleme`, `lignes`) vivent dans la partie « interface » de
  la sauvegarde : le moteur ne les connaît pas.

## 21. Décisions permanentes (0.8a15, 18 décembre 2026)

Règles 0.8 seulement (`world.offres_actives()`). Paramètres : `donnees.json`, `offres.permanent`
(`outillage` 1,25 ; `transfert` 2,0 ; `essai` 20 000 ; `essai_delai` 4).

- `O.permanente(world, c, type, arg)` fabrique une offre « permanente » au plein tarif, ou `{}` ;
  `O.refus_permanente` dit pourquoi. Types : `outillage` (modernisation, ou extension tant que des places ne sont pas
  couvertes ; pas de condition d'utilisation ; trois modernisations au plus), `transfert` (arg : clef de technologie ;
  année atteinte, pas de brevet, à partir de `des_t` ; prix : 200 % de ce qui reste à financer, quel que soit le
  programme en cours), `essai` (arg : nom du modèle en vente depuis un trimestre au moins ; adversaire : la voiture de
  même carrosserie la plus vendue ; un par an, mémoire `offres_mem["essai_perm"]`).
- `C.decide` (commande `decide`, arguments `kind` et `arg`) pose l'offre et l'accepte sur-le-champ par `O.accepter` :
  mêmes effets que l'occasion (chantier d'outillage, technologie et brevet acquis, verdict tiré d'après l'identifiant).
  En cas de refus, rien ne reste en attente.
- L'essai demandé est une dépense du trimestre (`spend["essai"]` → `last["essai"]`, comptée avec la prime, le
  savoir-faire et l'outillage).
- Les IA n'appellent pas `decide` : les scénarios de référence sont inchangés.

## 22. Règles 0.9 : coups bas (0.9a1, 18 décembre 2026)

`world.regles == "0.9"` (`World.coups_actifs()`) ; tout ce qui vaut en 0.8 vaut en 0.9. Module `moteur/coups.gd`,
paramètres `donnees.json`, « coups ».

- `K.chiffres(world, c, type, cible)` : prix, chances, risque, gain attendu, et la raison si le coup est impossible
  (un seul coup par trimestre et par entreprise ; même coup, même cible : `pause` trimestres ; financement ; pas de
  débauchage sans programme en cours chez la cible).
- `K.lancer` : deux tirages (réussite, découverte) d'un hasard propre au coup, `hash([graine, t, auteur, type, cible])`.
  Espionnage : `espions[cible] = t + 4` et avance de recherche plafonnée à 95 % du coût. Débauchage : recul chez la
  cible, avance chez l'auteur. Sabotage : `sabotage_t`, `sabotage_part` chez la cible, lus par `produce` comme le
  chantier d'outillage. Découvert : amende et réputation. Dépense : `spend["coups"]` → `last["coups"]`.
- `K.debut_de_trimestre` (appelé par `C.advance` après les décisions des IA) : le service de sécurité se paie ; chaque
  IA peut tenter un coup contre l'entreprise la mieux valorisée (trésorerie d'au moins quatre fois le prix plus l'amende).
- Commandes : `coup` (`kind`, `target`), `set_security` (`on`). Champs sauvegardés de l'entreprise : `coups_mem`,
  `securite`, `sabotage_t`, `sabotage_part`, `espions`.
- Scénarios : la photographie d'un trimestre ajoute, en 0.9 seulement, les frais de coups, la sécurité, le trimestre
  de sabotage, les espions et l'avancement de la recherche.
- `K.chiffres` donne aussi, pour le sabotage, `util` (taux d'emploi de l'usine visée au trimestre précédent) et `perte`
  (voitures qu'elle perdrait : capacité × (util − (1 − part)), 0 si elle a de la marge). `K._utile` : les IA ne tentent
  qu'un coup qui rapporte (recherche à copier, programme à retarder, perte > 0). Cible des IA : le mieux valorisé avec
  la probabilité `ia.premier`, sinon un autre constructeur au hasard.
- Espionnage : la technologie copiée est d'abord notre programme en cours si la cible le maîtrise ou le cherche.
- Outillage permanent : coefficient `offres.permanent.outillage_09` (1,5) en règles 0.9, `outillage` (1,25) avant.
- Sabotage réussi : la victime paie la remise en état, `reparation` × part × capacité, indexée (`spend["coups"]`).

## 23. Règles 0.9b : concessions gérées une par une (0.9a2, 19 décembre 2026)

`world.regles == "0.9b"` (`World.reseau_actif()`) ; tout ce qui vaut en 0.9 vaut en 0.9b. Module `moteur/reseau.gd`,
paramètres `donnees.json`, « reseau ». Les accès rapides (lus par le marché) sont dans `moteur.gd`.

- **Qui sert qui** : `E.desservant(comp, d)` : la concession dont le terrain porte le mieux dans le quartier d ; "" si
  aucune n'y porte mieux que `COV_NO_DEALER`. La couverture (`E.coverage`) ne change pas.
- **Halls** : `comp.halls[quartier] = {places, auto, vitrine, remise}`. `vitrine` retient le **nom d'origine**
  (`base_name`) des modèles exposés : un restylage garde sa place. Places : `places` (2), `places_vitrine` (3) sur un
  terrain en vue, jusqu'à `places_max` (5) ; `R.cout_agrandir`, `R.agrandir` (immobilisé dans `dealer_book`).
- **Marché** (`E.district_shares`) : pour chaque entreprise et chaque quartier, le hall de la concession qui le sert.
  Modèle non exposé : poids × `catalogue` (0,45). Remise r : prix perçu × (1 − r × `visible`) — une remise se sait
  moins qu'un prix affiché. Quartier que personne ne sert : exposé s'il l'est quelque part, pas de remise. Sans hall
  (entreprise qui n'a pas encore tourné, concession à l'étude dans une prévision) : tout est exposé.
- **Recette** (`E.run_quarter`) : prix encaissé = prix × (1 − remise moyenne sur les quartiers où la voiture se vend) ;
  `m.last["remise"]`, `m.last["par_quartier"]`. `E.forecast` retranche la recette abandonnée.
- **Mise en ordre** : `R.regler(world, comp)` après chaque commande acceptée et au début de chaque trimestre
  (`R.debut_de_trimestre`, appelé par `C.advance`) : un hall par concession, hall automatique regarni par
  `R.classement` (demande des quartiers servis), hall tenu à la main débarrassé des modèles retirés (le successeur
  prend la place).
- **Avant de décider** : `R.effet(world, comp, k, changement)` : écart de ventes et de marge du trimestre, tout le
  réseau, avec et sans le réglage ; ne modifie rien. `R.meilleure_remise`. `R.bilan` : ventes par modèle, recette,
  marge, frais fixes et résultat d'une concession au dernier trimestre.
- **Concurrents** : halls automatiques ; un agrandissement au plus par trimestre si le gain prévu sur `retour`
  trimestres couvre le prix et que la trésorerie dépasse le prix de 400 000 ; remises réglées une fois par an au taux
  que la prévision annonce le plus rentable.
- Commandes : `set_showroom` (`district`, `models` : rangs ; sans liste, automatique), `set_discount` (`district`,
  `rate` au barème `remises`), `enlarge_hall` (`district`). Champ sauvegardé : `halls`.
- Scénarios : la photographie d'un trimestre ajoute, en 0.9b seulement, `reseau` : [quartier, places, auto, vitrine,
  remise] par concession.

## 24. Règles 0.9c : ateliers et après-vente (0.9a3, 19 décembre 2026)

`world.regles == "0.9c"` (`World.apres_vente_actif()`) ; tout ce qui vaut en 0.9b vaut en 0.9c. Paramètres
`donnees.json`, « apres_vente » ; calcul de l'atelier dans `moteur.gd` (`E.atelier`, `E.attrait_atelier`), décisions
dans `reseau.gd`.

- **Parc** : `comp.parc[quartier]`, voitures de la marque en circulation. À chaque trimestre, après les ventes :
  parc × (1 − `usure`) + ventes au détail du trimestre dans le quartier (`world.market`). Les flottes n'y entrent pas.
- **Atelier** : clés du hall `atelier`, `tarif` (`modere`, `normal`, `eleve`), `atelier_t`, `atelier_prix`. Ouverture
  `R.ouvrir_atelier` (prix `ouverture` indexé, immobilisé dans `dealer_book`) ; fermeture `R.fermer_atelier` (valeur
  comptable restante, amortie au taux des concessions, passée en perte).
- **Trimestre** (`E.atelier`, sur le parc du début du trimestre) : parc des quartiers que sert la concession
  (`E.desservant`) ; entretiens = parc × `fidelite` du tarif ; recette = entretiens × `entretien` × salaires × `prix`
  du tarif ; coûts = entretiens × `entretien` × salaires × `cout` ; frais = `frais` × salaires. Dans les comptes :
  `last["ateliers"]`, `last["av_recette"]`, `last["av_couts"]`, ajoutés au résultat d'exploitation et à la trésorerie
  (pas au chiffre d'affaires des voitures).
- **Marché** : pour les quartiers que sert une concession avec atelier, le poids de chaque modèle de la marque est
  multiplié par exp(`attrait` × `attrait` du tarif).
- **Avant de décider** : `R.chiffres_atelier` (résultat aujourd'hui, parc projeté à `terme` trimestres au rythme des
  ventes du dernier trimestre et résultat à terme, gain de ventes) ; `R.effet` ajoute l'écart de résultat de l'atelier
  pour un changement d'ouverture ou de tarif ; `R.meilleur_tarif`.
- **Concurrents** (`R._ateliers_ia`, une fois par an à partir de 1952) : chaque atelier prend le tarif le plus rentable ;
  puis au plus un atelier ouvert, là où le gain à terme × `retour` couvre le prix (trésorerie : prix + 400 000).
- Commandes : `open_garage` (`district`, `tariff`), `close_garage` (`district`), `set_garage_tariff` (`district`,
  `tariff`). Champs sauvegardés : `parc`, clés d'atelier des halls.
- Scénarios : en 0.9c seulement, chaque entrée de `reseau` porte en plus [atelier, tarif], et `apres_vente` donne le
  parc total, la recette et les coûts des ateliers du trimestre.

## 25. Règles 0.9d : offres variées, concurrents à égalité (0.9a4, 19 décembre 2026)

`world.regles == "0.9d"` (`World.variete_active()`) ; tout ce qui vaut en 0.9c vaut en 0.9d. Paramètres
`donnees.json`, « offres » : « variete », « salon », « rallye ».

- **Rotation** (`O._proposer`) : `offres_mem["n_<type>"]` compte les offres de chaque famille faites à l'entreprise.
  Pause d'une famille : `pause_type` × min(`pause_max`, 1 + n). Tirage parmi les offres possibles : poids 1 / (1 + n)².
- **Salon** (`O._salon`, la directrice) : trimestres `trimestres` de l'année, notoriété ≤ `plafond`. Acceptée : dépense
  `stand` indexée (`spend["promotion"]`), notoriété + `notoriete` (+ `nouveaute` si un modèle a moins d'un an). La
  notoriété revient ensuite vers sa cible comme d'habitude (un quart de l'écart par trimestre). `O.gain_notoriete` :
  4 × l'écart de marge prévu du trimestre avec le surcroît de notoriété, plafonné par l'usine.
- **Rallye** (`O._rallye`, l'ingénieur) : le modèle le plus performant, face à la meilleure performance des concurrents.
  p(abandon) = clamp(`abandon_base` + (`abandon_fiab` − fiabilité) / 100, 5 %, 50 %) ; p(victoire) = (1 − p(abandon)) ×
  1 / (1 + exp(−(perf − perf adverse) / `ecart`)). Tirage `hash([graine, id, entreprise, "rallye"])`, issue dans
  `o["issue"]`. Victoire : notoriété et réputation ; arrivée : un peu de notoriété ; abandon : réputation en baisse.
- Comptes : `last["promotion"]`, avec les autres dépenses exceptionnelles.
- **Concurrents** : `IA.answer_offers` (Salon si gain ≥ 1,2 × le stand ; rallye si victoire ≥ 35 % et abandon ≤ 25 %) ;
  `IA._decisions_permanentes`, à partir de 1952, une par trimestre au plus, pour les familles de `variete.ia` :
  outillage au plein tarif s'il se rembourse en douze trimestres au plus et dans la première moitié du temps restant,
  essai de presse à 65 % de chances ou plus. Le savoir-faire au double tarif, essayé, leur coûtait 1,8 M€ de valeur
  à deux en dix ans : écarté. `K.debut_de_trimestre` : une fois par an, l'IA la mieux valorisée engage le service de
  sécurité, les autres le congédient.
- Scénarios : rien de plus dans la photographie (les effets passent par les comptes, la notoriété et la réputation).

## 26. Règles 0.9e : la chronique (0.9a6, 19 décembre 2026)

`world.regles == "0.9e"` (`World.chronique_active()`) ; tout ce qui vaut en 0.9d vaut en 0.9e. Données :
`donnees.json`, « chronique » — une liste comme « histoire », avec en plus `cle`, `titre`, `decor` (ce que la ville
montre) et `decor_fin` (si le décor dure plus longtemps que l'effet). `D.CHRONIQUE` : [début, fin, effets, message,
clé, décor, fin du décor, titre].

- `E.update_events` : en 0.9e, les effets « fuel », « demand », « eco » et « strike » de la chronique se multiplient
  à ceux de l'histoire, et le message part dans les nouvelles au premier trimestre de l'événement.
- `E.chronique(world, cle)` : les effets qui n'ont pas d'indice à eux — « steel » (multiplie le prix des matières
  dans `unit_cost`), « fiab » (multiplie le poids de la fiabilité dans `utility_base`), « rallye » (0 : `O._rallye`
  ne propose rien). Recalculés quand `world.t` change (`world.chron_t`, `world.chron`), jamais sauvés.
- `E.decors(world)` : décors en cours, pour la carte (`Carte.decors_de`, `jeu/chronique.gd`). `E.evenement_de_l_annee`.
- Hors 0.9e : `chronique()` rend 1, `decors()` rien ; les scénarios antérieurs sont inchangés à l'octet.
- Scénarios de référence : `trio_chronique_1950_1960` et `ia_trio_chronique_1950_1975`. Test : `tests/test_chronique.gd`.
- Les concurrents ne prévoient pas les événements : ils les subissent comme le joueur, et refont leurs prix comme
  d'habitude.

## 27. Règles 0.9f : le prix des terrains (0.9a7, 20 décembre 2026)

`world.regles == "0.9f"` (`World.foncier_actif()`) ; tout ce qui vaut en 0.9e vaut en 0.9f. Données : `donnees.json`,
« foncier » (coefficient par quartier, `proche_mairie`, `portee_mairie`). `D.Lot.cost_foncier` est calculé au
chargement : `DEALER_OPEN × coef[quartier] × √(valeur / LOT_COST_REF) × (1 + proche_mairie × max(0, 1 − distance /
portee_mairie))`, arrondi au millier ; `D.Lot.distance` vient de `distance_centre` dans la carte.

- `E.dealer_cost(world, id)` rend `cost_foncier` en 0.9f, `cost` avant. Tout prix de terrain passe par lui.
- `E.lot_supplement(world, id)` : ce qu'un terrain de départ coûte en plus de la concession ordinaire comprise dans la
  fondation ; négatif en 0.9f pour un terrain moins cher (la différence revient en trésorerie et la valeur comptable
  des concessions baisse d'autant), jamais négatif avant. `E.found_lots(world, comp, lots)` prend désormais le monde.
- Portée, vitrine et frais fixes des concessions ne changent pas : seul le prix suit le quartier.
- Scénarios de référence : `trio_foncier_1950_1960` et `ia_trio_foncier_1950_1975`. Test : `tests/test_foncier.gd`.

## 28. Règles 0.9g : concessions multiples, lignes, campagnes, équipes de recherche, enveloppe (0.9a8)

### Plusieurs concessions dans un même quartier

`World.annexes_actives()`. `Company.annexes` : `[{"q": quartier, "lot": id}]`, sauvé seulement s'il n'est pas vide.
`dealer_open` sur un quartier déjà servi ouvre une annexe (`C._annexe`, `E.open_annex`) ; `annex_close` la ferme
(`E.close_annex`, valeur comptable au prorata des concessions) ; `dealer_close` ferme aussi les annexes du quartier.
- `coverage` et `desservant` : la portée d'une annexe compte comme celle d'une concession, la meilleure l'emporte ;
  une annexe sert ses clients par le hall de son quartier.
- `frais_concessions` (charges fixes, prévision et compte de résultat) : une annexe coûte `dealer_fixed` de son quartier.
- Hall : chaque annexe ajoute `places` (ou `places_vitrine`) au hall de son quartier (`R.places_base`, `E.open_annex`).
- Notoriété : une annexe compte comme une concession (`AW_PAR_CONCESSION`, plus `LOT_VITRINE` en vue).
- `E.lot_owner` voit les annexes ; `E.dealer_forecast` d'un quartier servi passe par `_annex_forecast`.
- Les IA n'ouvrent pas d'annexes. Test : `tests/test_annexes.gd`.

### Les lignes de carrosserie
`Spec.ligne` ("a" ronde, "b" basse, "" avant 0.9g) ; `make_spec(..., ligne)` applique `donnees.json` « lignes »
(utilite, confort, prestige : points ajoutés ; cda, labor : facteurs). La recette d'une fiche n'a un sixième élément
que s'il y a une ligne. `design_model` accepte « ligne » en 0.9g (par défaut `E.ligne_par_defaut` : Adler "b", les
autres "a") et la refuse avant ; les modernisations et les restylages gardent la ligne. Test : `tests/test_lignes.gd`.

### Les campagnes de publicité
`Company.campagnes` : `[{"type", "cible", "reste"}]` ; `donnees.json` « campagnes » (cout, cible aucune/modele/quartier,
notoriete, attrait, quartiers, annee, duree_max). `E.attrait_campagnes` s'ajoute à l'utilité du modèle dans
`district_shares` ; `E.notoriete_campagnes` à la notoriété visée ; `E.cout_campagnes` passe avec la publicité (charges
fixes, compte de résultat). Chaque trimestre, `reste` baisse d'un ; à zéro, la campagne s'arrête. Commandes
`campaign_start` (type, duree, cible) et `campaign_stop` (index). Test : `tests/test_campagnes.gd`.

### Les équipes de recherche
`Company.labos` : `[{"tech", "budget"}]` ; `donnees.json` « equipes_rd » (salaire, max). Au pas de recherche, chaque
équipe consomme son budget (dans la limite de ce qui reste à financer et de la trésorerie) et son salaire, comptés dans
`last["rd"]` ; un programme mené par une équipe aboutit comme celui de la première (brevet au premier arrivé) et
libère l'équipe. `E.cout_labos` entre dans les charges fixes. Commandes `lab_hire`, `lab_fire`, `lab_set` (index, tech,
budget) ; `set_research` refuse un programme déjà mené par une équipe. Test : `tests/test_labos.gd`.

### L'enveloppe au maire
`Company.faveur_t`, `enveloppe_t` ; `donnees.json` « pot_de_vin ». `E.en_faveur`, `E.prix_terrain` (prix de la commune
moins `remise_terrain`), `frais_concessions` × (1 − `remise_frais`). La commande `bribe` passe le coût en coups bas
(payé avec le trimestre). `K._scandales`, au début de chaque trimestre de faveur : tirage reproductible, amende (en
coups bas), réputation, fin de la faveur, nouvelle « SCANDALE À LA MAIRIE ». Test : `tests/test_pot_de_vin.gd`.

Scénarios de référence 0.9g : `trio_lignes_1950_1960` et `ia_trio_lignes_1950_1975`.

### Compléments 0.9a9 (audit de la 0.9a7)

- Prix des terrains : un écart tiré par partie, ±8 % par quartier et ±12 % par terrain (`E.alea_terrain`, graines
  `[seed, "quartier", q]` et `[seed, "terrain", id]`).
- Match de presse : les deux voitures sont notées au prix du dernier trimestre terminé (`m.last["prix"]`,
  `O.prix_essai`), à défaut au prix affiché.
- Débauchage : `avancement = max(avant, min(0,95 × coût, avant + élan))` : jamais de recul.
- Outillage : une modernisation par trimestre (`chantier_t == t` bloque, offre comme décision).
- Fermer une concession ferme d'abord son atelier (`R.fermer_atelier`), y compris pour l'IA.
- Valeur des terrains : `Company.livre_lots` (terrain → valeur au bilan), remplie à l'achat (`E.noter_terrain` : prix
  payé ; à la fondation, le seul supplément), amortie au taux des concessions ; une fermeture retire cette valeur
  (bornée par `dealer_book`), la moyenne pour un terrain non suivi (partie reprise d'avant la 0.9g).

## 29. Règles 0.10 : les concurrents suivent le joueur sur un segment qui rapporte (0.14a4, 25 décembre 2026)

Bloc `regles_010.suiveurs` de `donnees.json` ; code : `IA.segment_convoite`, `IA._rang_suiveur` et le bloc
« 0.14a4 » de `IA.ai_decide`. Rien de tout cela dans les règles antérieures ni dans les scénarios de référence.

- **Segment convoité** : une carrosserie que le joueur vend (voiture en vente depuis `trimestres` = 2 au moins),
  qu'aucun concurrent n'a au catalogue ni en chantier, et dont la marge du dernier trimestre (ventes × marge
  unitaire, `E.unit_margin`) atteint `marge` = 150 000 F. S'il y en a plusieurs, la plus lucrative. Rien avant le
  trimestre `des_t` = 3, ni sans joueur en activité (le joueur automatique des mesures en tient lieu).
- **Réponse** : un concurrent qui n'a rien en chantier, n'est pas en repli, et dont le dernier modèle date de
  `delai` = 6 trimestres au moins (au lieu de 8) cherche la meilleure voiture de cette carrosserie
  (`best_design` limité à elle). Il la met en chantier si elle se rembourse en `retour` = 16 trimestres (au lieu de
  12), si elle ne remplace pas un modèle de moins de quatre ans et si sa caisse le permet (mêmes conditions que pour
  un modèle ordinaire). La nouvelle « … met en chantier une berline : votre succès sur ce marché n'est pas passé
  inaperçu. » l'annonce.
- **Le mieux placé d'abord** : le concurrent qui partage le plus de quartiers avec le joueur répond le premier ;
  chaque autre attend `patience` = 2 trimestres de plus par concurrent mieux placé que lui (compteur
  `ai_mem["convoite"]`, remis à zéro dès que le segment n'est plus à prendre). Une fois une voiture en chantier, le
  segment n'est plus convoité : une seule réponse.
- **Effet mesuré** (`tests/diag_suiveurs.gd`, joueur automatique ouvrant avec une carrosserie imposée, graines 31 et
  32, quatre villes) : le joueur reste seul 8 trimestres sur une berline, un break ou un utilitaire, au lieu de 10,
  16 et 33 en moyenne. Citadine et coupé, déjà disputés, ne changent pas.

## 30. Règles 0.10, jeu complet : la valeur boursière et les actionnaires (0.15a2, 25 décembre 2026)

Bloc `regles_010.bourse` de `donnees.json` ; code : `T.Company.survaleur` et `value` (types.gd), bloc « 0.15a2 » de
la fin du trimestre et `E.poser_cote` (moteur.gd). Actif seulement dans une partie de plus de `demo_t` = 44
trimestres : la démonstration 1950–1960, les règles antérieures et les scénarios de référence gardent la valeur
comptable.

- **Valeur boursière** : `value()` = actif net comptable (caisse − dettes + usine + concessions + modèles + stocks)
  + **survaleur** = `multiple` = 12 années du bénéfice annuel moyen des `trimestres` = 12 derniers trimestres, jamais
  négative ; une entreprise plus jeune est jugée sur les trimestres qu'elle a (annualisés). Tout ce qui se classe
  ou se décide « à la valeur » (classement, palmarès, coups des concurrents) suit.
- **Actionnaires** : à chaque fin d'année (dernier trimestre) à partir du trimestre `des_t` = 44 (fin 1961), une
  entreprise sans dette verse `part` = la moitié de la caisse qui dépasse sa réserve — `reserve_trimestres` = 6
  trimestres de frais fixes (usine, concessions, frais généraux, recherche, publicité), au moins
  `reserve_mini` = 2 500 000 F — arrondi au millier, à partir de 10 000 F. Le versement sort de la caisse, pas du
  résultat ; il s'ajoute à `dividendes` (gardé dans la sauvegarde s'il n'est pas nul) et à `last["dividende"]`.
- **Pourquoi** : la valeur comptable n'est que la somme des bénéfices depuis 1950. Sur six carrières de 104
  trimestres, le premier de 1955 l'était encore en 1975 dans les six, alors que le meilleur résultat annuel changeait
  de mains deux à huit fois après 1965. **Effet mesuré** (mêmes six carrières) : écart final entre le premier et le
  deuxième de 1,5 à 2,8 fois avant, de 1,0 à 1,8 fois après ; le premier change après 1960 dans deux carrières sur
  six (quatre et sept fois), aucune avant. Montclair reste devant dans les quatre autres : il y gagne réellement
  plus que les autres chaque année.

## 31. Règles 0.10, jeu complet : le contenu de 1960–1975 (0.15a3, 25 décembre 2026)

Tout ce qui suit demande `T.World.complet()` : règles 0.10 et plus de `bourse.demo_t` = 44 trimestres. Dans la
démonstration, les règles antérieures et les scénarios de référence, rien n'existe.

- **Moteurs et technologies** (`regles_010.complet`, chargés à la suite par `D._charger_complet`, marqués `complet`).
  `World.an_moteur` et `World.an_tech` donnent leur année, 9999 hors du jeu complet : tout le code qui compare une
  année à la date passe par eux. Moteurs : 1,1 L alu (1962), 1,6 L double arbre (1965), Diesel 2,0 L (1967), V6 2,6 L
  (1970), 1,0 L économe (1972). Technologies : traction avant (1962), boîte automatique (1963), hayon (1964), soudage
  automatisé (1968), anticorrosion (1970), cinq vitesses (1971), allumage électronique (1973). Leurs effets sont dans
  les données (`effets`) et appliqués par `E.make_spec`, `unit_cost`, `effective_fiab`. `D.option_convient` : le hayon
  ne se monte que sur citadine et berline, la boîte automatique pas sur citadine ni utilitaire.
- **Recherche de la meilleure voiture** (`IA.best_design`) : au-delà de quatre options maîtrisées, elles s'ajoutent
  une à une, la plus rentable d'abord, au lieu d'essayer toutes les combinaisons.
- **Clientèle sportive** (`regles_010.sport`, `E.gout_sport`, `E.envie_sport`) : pour un coupé, l'attrait gagne
  jusqu'à 0,8 × moyenne des goûts du quartier pour performances et prestige × performances (0 à 40, 1 à 85). De 1959 à
  1968 ; divisée par le renchérissement de l'essence.
- **Choix industriel** (`regles_010.industrie`, `E.industrie_termes`, `E.lancer_industrie`, commande `industrie`,
  `IA._choisir_industrie`) : à partir de 1962, une fois pour toutes. Moderniser : 2 000 F par place, quatre
  trimestres avec un quart de l'usine à l'arrêt, puis assemblage −15 % et frais fixes −10 %. Seconde usine : 300
  places à 4 000 F, six trimestres, refusée par la préfecture à qui vend plus de 35 % des voitures de la ville. Un
  concurrent compare gains, coût et ventes perdues pendant les travaux, sur 16 trimestres.
- **Importateurs** (`bellandi.importateur`, `kessler.importateur`, `E.importateur`) : 30 % du développement, 40 % des
  frais d'usine, arrivages augmentés à la demande jusqu'à un contingent (260 et 600 voitures par trimestre).
- **Kessler** (`regles_010.kessler`) : constructeur allemand de voitures populaires, T3 1968 (fin des droits de douane
  dans le Marché commun), avec ses techniques, une marque connue et 6 MF de sa maison mère. Il ne vient pas s'il ne
  reste pas de terrain dans deux quartiers.
- **Effet mesuré** sur quatorze carrières de 104 trimestres (graines 31 à 34, sept villes), avec la 0.15a2 puis la
  0.15a3 : le premier change après 1960 dans 4 puis 6 carrières ; Montclair finit premier dans 11 puis 8 ; Bellandi
  survit jusqu'en 1975 dans 0 puis 8. L'écart moyen entre le premier et le deuxième ne se resserre pas (1,5 puis 1,7).

## 32. Règles 0.10 : ouvertures au sort, cote lissée (0.15a4, 25 décembre 2026)

- **Ouvertures** (`regles_010.depart`) : quand la ville a un visage (toute partie neuve du joueur), `setup_ai` tire les
  deux quartiers, les terrains et la carrosserie de départ des concurrents parmi les choix dont le score atteint
  `quartier` = 75 %, `terrain` = 85 %, `voiture` = 75 % du meilleur. Tirage propre (`depart:<graine>`), qui ne prend rien
  au hasard de la partie. Sans visage (parties de référence) : le meilleur choix, comme avant.
- **Survaleur** (remplace la formule de la section 30) : `multiple` × 4 / 12 × la moyenne, sur les quatre dernières fins
  de trimestre, de la somme des douze derniers bénéfices. Les trimestres d'avant la fondation comptent pour zéro.

## 33. Règles 0.10 : « L'usine » (0.15a5, `World.chaine`)

`World.chaine` est vrai dans les parties neuves du joueur, jamais dans les parties de référence ni les sauvegardes
d'avant. Module `moteur/usine.gd`, données `regles_010.chaine`.

- **Chaîne** : besoins de chaque poste d'après la gamme (`besoins`), débits d'après les équipes et les machines
  (`debits`) ; en automatique, la capacité ; à la main, 1,08 × le débit du poste le plus lent. Cadences : douce 0,9,
  forcée 1,12, avec leur effet sur la fiabilité, le prestige et l'humeur du personnel.
- **Parc** : `places_parc` = capacité × (0,4 + 0,2 × agrandissements, trois au plus) ; `debordement` : location et décote.
- **Sites** : `usine_batir`, `usine_corps`, `usine_vendre` ; `Us.repartir` donne aux usines réservées leur carrosserie.

## 34. Règles 0.10 : les grandes décisions (0.15a6)

Module `moteur/carrefours.gd`, données `regles_010.carrefours`. `C.advance` : `Cf.trancher` avant le trimestre (choix des
concurrents, choix par défaut du joueur), `Cf.actualiser` après. Les effets en cours sont dans `Company.cf` (salaire,
voiture, fiab, prestige, eco, attrait, fixe, capacite, geste), recalculés au chargement ; seuls les choix sont sauvés.

## 35. Règles 0.10 : l'étranger, les banques, les enchères (0.15a7)

- **Export** (`moteur/export.gd`, `regles_010.export`) : chaque pays est un quartier à part (mêmes calculs d'attrait),
  avec une force locale `rivaux` ajoutée à l'option « ne pas acheter ». `preparer` tire les commandes au début du
  trimestre, `livrer` sert après la ville, `cloturer` fait bouger la notoriété. Chiffre d'affaires, coût et garantie
  entrent dans le compte ; pas de commission de concession sur ces voitures. `produce` ajoute les commandes attendues.
- **Banques** (`moteur/banques.gd`) : un prêt ordinaire (`Company.prets`) marqué du nom de la banque ; remboursé par
  `loan_payments`. Plafond : base + part du chiffre d'affaires de l'année.
- **Enchères** (`moteur/encheres.gd`) : `rival` tire de la graine, du terrain et du semestre ; `dealer_open` accepte une
  `mise` ; `enchere_ceder` donne le terrain au concurrent.
- **Gamme** : `Company.gamme` (5) remplace `MAX_MODELS` (4) pour le joueur.

## 36. Règles 0.10 : ce qui laisse le classement bouger (0.16a1)

Tout est dans `regles_010.essor` et ne vaut que si `World.chaine`.

- **Partage à l'étranger** (`Export.partager`) : au plus fort reste, en nombres entiers ; à égalité, la priorité tourne
  d'un trimestre à l'autre. La somme livrée vaut toujours le plus petit de « commandé » et « en stock ».
- **Livrables** (`Export.livrables`) : la demande d'un pays, et ce que l'usine peut y envoyer au rythme du trimestre.
- **Permis** : en 1960, 1965 et 1971, un agrandissement de plus pour chacun (`agrandissements_restants`), sauf au-delà de
  40 % des ventes de la ville.
- **Lassitude** (`cf["banal"]`, posé par `Carrefours.recalculer`) : au-delà de 35 % des ventes de la ville sur un an,
  l'attrait de toute la gamme baisse. Pas à l'étranger. Se recalcule au chargement (`Carrefours.actualiser`), une fois
  toutes les entreprises relues.
- **Directions** (`IA.directions`, au début de chaque trimestre) : endormie, audacieuse ou ordinaire, pour 3 à 6 ans ;
  tirée de la graine, du nom et du trimestre. Dans `ai_mem` : `forme`, `forme_fin`, `relances`.
- **Autres usines** (`IA._batir_ailleurs`) : à partir de 1958, sur les terrains de la carte ; un reste toujours libre.
- **Suiveurs** : délai de trois trimestres au lieu de la valeur du bloc `suiveurs`.

Mesure : `tests/diag_carrieres.gd` (une ligne JSON par carrière), lue par `outils/mesures/carrieres.py`.

## 37. Règles 0.10 : la percée, les alliances, les filiales (0.16a5)

Tout ne vaut que si `World.chaine`. Données : `regles_010.essor.percee`, `regles_010.essor.alliance`,
`importateur.filiale`.

- **Percée** (`IA.percee`) : parmi les trois plus gros marchés où la maison n'est pas, la concession et la meilleure
  voiture pour elle, chiffrées ensemble. Dépense : terrain, étude et places d'usine manquantes. Gain par trimestre : marge
  de la gamme avec les deux, moins la marge d'aujourd'hui, les frais de la concession et ceux des places. Retenue si le tout se
  rembourse en 16 trimestres et laisse la réserve en caisse. La fonction ne change rien à l'entreprise : le joueur la voit
  (`jeu/attention.gd`, `Principal.percee`), les concurrents l'appliquent (`IA._faire_percee`), une fois par an au plus tôt.
- **L'usine suit la voiture** : `ai_mem["percee_places"]` garde les places prévues ; elles sont achetées le trimestre avant la
  sortie, au plus ce que la caisse et la moitié du crédit permettent. Jusque-là, pas d'autre concession. Sans cette règle, la
  nouvelle voiture prenait les places de la gamme de luxe, et la maison allait à la faillite.
- **Alliances** (`IA.alliances`, après `IA.directions`) : un concurrent historique qui vaut depuis quatre trimestres moins de
  55 % du premier reçoit un apport (20 % de la valeur du premier, plafonné), un coût de revient ramené à 0,94 au plus, les
  techniques déjà connues ailleurs et un agrandissement. Une fois par constructeur, quatre ans au moins entre deux.
- **Filiales** : `frais_siege` et `frais_concessions` allégés pour les importateurs (`siege`, `agents`).
- **Gamme** : à partir du trimestre 40, `Company.gamme` des concurrents vaut celle du joueur.

Mesures : `tests/diag_detail.gd` (une carrière, tous les deux ans) et `tests/diag_carrosseries.gd` (valeur de chaque
carrosserie en première voiture), en plus de `tests/diag_carrieres.gd`.

## 38. La suite de la chronique, 1961–1975 (0.17a1)

`World.suite_active()` : `chaine` et `complet()`. Données : `regles_010.chronique_suite.liste`, même format que `chronique` ;
`E.chroniques(world)` rend l'une, ou les deux à la suite. Une entrée sans titre ni message ne fait que montrer un décor.

- **Poids des notes** : `perf`, `confort`, `prestige`, `utilite` s'ajoutent à `fiab`. Dans `utility_base`, une note gagne
  `(valeur − 1) × poids du quartier × note / 100`. Hors de la suite, le calcul est inchangé au bit près.
- **`taux`** : multiplie l'intérêt du découvert et celui des nouveaux prêts des trois banques (`Bq.taux`). Un prêt signé garde
  le sien ; la pénalité au-delà de la ligne de crédit ne change pas.
- **`change`** : multiplie le prix de nos voitures vu de l'étranger, douane et transport compris (`Ex.commandes_pays`).
- **Décisions** : cinq de plus dans `carrefours.liste`. `Company.cf` accepte `perf` et `confort` (points, `E.scores`).
  « historiques » : un importateur n'est pas concerné.
- **Télévision** : `campagnes.television`, `des_t` 75, `complet`. `IA._tele` la prend pour quatre trimestres si elle rapporte tout
  de suite 1,1 fois son prix et si la caisse en vaut six fois le prix.

## 39. La ville de la partie et le rachat d'îlots (0.18a1)

- **`World.ville`** : clé de `ville/cartes/index.json` ; `""` pour la ville d'origine (toutes les parties d'avant, les scénarios de
  référence, les défis). Donnée à `IA.new_world(…, visage, ville)`. Dans la sauvegarde seulement si elle n'est pas vide.
- **`D.charger_ville(cle)`** remplace `D.LOTS`, `D.LOTS_IN` et `D.BATIS_IN` : une seule ville à la fois. `IA.new_world` et
  `Sauvegarde.world_from_dict` l'appellent ; une ville inconnue refuse la partie proprement.
- **Acheteurs** : la part d'îlots de chaque quartier (`parts`) multiplie ses acheteurs dans `IA.donner_visage`, avant que le total
  soit ramené à celui de la ville de référence.
- **`D.BATIS_IN`** : les îlots de maisons d'une case, avec leur valeur calculée par les fonctions du générateur V5. `D.LOTS` les connaît
  aussi (`bati = true`), `LOTS_IN` non : `free_lots` ne les propose pas.
- **`E.racheter`** (`regles_010.ilots`, `World.chaine`) : l'ordre `dealer_open` sur un îlot bâti paie tout de suite, inscrit l'îlot dans
  `World.rases` et `Company.rachats` ; `_ouvrir_rachats` ouvre la concession (ou l'annexe) à la fin du trimestre.
  Prix : foncier × aléa × (1 + `maisons`) + `demolition`.
- **Concurrents** (`IA._open_on_lot`) : les deux meilleurs îlots d'un quartier sans terrain libre entrent dans leur comparaison.
- **Paysages (0.18a2)** : `D.paysage()` rend « cote », « riviere » ou « interieur ». `D.local(texte)` remplace dans un texte écrit pour la
  côte ce qui parle de la mer (`regles_010.locaux`) ; `charger_ville` l'applique sur place aux annonces de la chronique, aux terrains
  d'usine et aux visages, et rend les textes d'origine au retour sur la côte. Aucune règle ne change d'un paysage à l'autre.

## 40. Règles 0.10 : les crises (0.18a3)

Module `moteur/crises.gd`, données `regles_010.crises`, parties neuves (`World.chaine`).

- **Dates** : tirées de la graine (`date_vice`, `date_scandale`), rien à sauver avant qu'elles n'arrivent. Jamais le trimestre d'une
  autre grande décision (`_libre`).
- **Effort** (`effort`) : recherche des douze derniers trimestres (`Company.recherche_hist`, essais compris) / (recherche + bénéfices +
  un quart de la caisse au-delà d'un million). Essayé d'abord en part du chiffre d'affaires : le tirage tombait toujours sur le
  constructeur en difficulté, qui n'a plus de quoi chercher.
- **Poids** (`poids`) : ventes de trois ans × (0,03 + (1 − effort / 0,5)²) × essais (1,4, 1 ou 0,35). `risques` donne les parts ; leur somme
  peut rester sous 1 (« reference »).
- **La décision** passe par `moteur/carrefours.gd`, clé « vice » : même fenêtre, mêmes effets datés, comptés depuis la crise.
  `Company.carrefours["vice"]` garde le choix, `Company.crises` le reste (date, modèle, fuite, agent, profiteur).
- **Les autres** (`apres_choix`, `peser`) : tous gagnent un peu d'attrait ; le mieux placé reçoit un agrandissement et devient
  audacieux seize trimestres. Sans places d'usine en plus, il ne pouvait pas servir ces clients, et le premier revenait en deux ans.
- **Méfiance** : pendant seize trimestres, la réputation du constructeur touché remonte trois fois moins vite.
- **Exigence** (`fiab_attendue`) : jeu complet seulement ; pèse comme les attentes de confort et de performances.

## 41. Reprise d'une partie, vieillissement prévu, Salon, actionnaires (0.18a4)

**Reprise exacte.** `Jeu.charger` appelait `R.regler` pour chaque maison : les vitrines automatiques recevaient un trimestre trop tôt
les modèles sortis à la clôture, `ai_decide` lisait d'autres prévisions et la partie divergeait. `R.reprendre(world)` ne remet en
ordre que des halls absents partout (vieille partie) ou abîmés. Autres écarts trouvés par `tests/test_reprise.gd` (partie rechargée à
chaque trimestre, comparée en entier, tolérance 1e-9) : clés `livraisons` relues en « 24.0 », `halls` absent de la sauvegarde.

**Vieillissement** (`moteur/declin.gd`). `penalites` relit à une date à venir les termes de `utility_base` qui dépendent du temps (âge de
la ligne, confort, performances, fiabilité attendue, exigences de la carrosserie, sécurité) ; `tests/test_avenir.gd` vérifie l'égalité
au milliardième. `E.projection` porte l'écart d'attrait par voiture et par quartier le temps d'une prévision ; « x0 » désigne un projet.
`prevoir` multiplie par `concurrence` (`regles_010.declin`) : la part qu'une maison immobile garde d'une année à l'autre, mesurée sur
16 parties par `outils/diag_pression.gd` (0,98 par an jusqu'en 1959, 0,93 de 1960 à 1966, 0,97 ensuite). Ces chiffres ne servent
qu'à l'affichage : les concurrents décident comme avant.
- `gamme` : ventes sur cinq ans, causes, année où 35 % des clients seront partis ; `menacee` : 22 % en deux ans, après deux ans de vente.
- `projet`, `plus_durable` : une voiture à l'étude, et le choix de moteur ou de finition qui rapporte plus en moyenne sur trois ans.
- `gain_moyen` : marge en plus sur trois ans par rapport à ne rien faire (l'écran comparait aux seules ventes du jour).
- `modernisation` : restylage, finition et moteur, si remboursés en douze trimestres ; `carrosserie_de_plus` : en seize.

**Actionnaires.** `E.dividende` (la règle) et `E.dividende_prevu` (la prochaine assemblée) ; `last["dividende"]` alimente le bilan.

**Salon** (`moteur/salon.gd`, `regles_010.salon`). En octobre, à partir de 1951, parties neuves. Commandes `salon_stand` et
`salon_vedette` ; sans elles, `advance` juge avec la voiture que le public préférerait. Note du public : attrait moyen en ville, prix
pesé à 30 %, allure et performances en plus, nouveauté +0,35, hasard 0,15 tiré de la graine. Effets dans `Model.salon`
([début, fin, attrait, titre]) : vedette +0,08 deux trimestres, prix du public +0,26 un an, prix de la technique +0,12 un an et 3 points
de réputation, nouveauté hors de prix −0,14 trois trimestres. `World.salon` garde le palmarès. Les concurrents concourent aux mêmes règles.

**Patrons** (`jeu/rivaux.gd`). Réactions du trimestre, sans effet sur les comptes ; mémoire dans `Jeu.voix`.
**Couleurs** (`Jeu.couleurs_venues`). Bellandi et Kessler prennent une livrée de rechange à moins de 10 points d'écart (OKLab).

## 42. Causes des ventes, tirage de la panne, réussites (0.18a5, 0.18a6)

**Les causes d'un mouvement** (`jeu/explication.gd`). `effets(jeu)`, lu juste avant de jouer le trimestre, donne les ventes prévues avec
et sans chaque chose qui passe : sa propre panne (attrait de la conduite et de la fuite, réputation pas encore revenue), la panne d'un
concurrent, un prix du Salon, la réclame, et un prix changé depuis la clôture. D'un trimestre à l'autre, la différence est la part du
mouvement. `mouvement(a, b)` se montre dès 12 voitures et 15 % d'écart : trois causes au plus, la plus lourde d'abord. L'agent parti
après une panne est nommé. Pire cas mesuré sur une partie de 1969 : une dizaine de prévisions, 8 % de la durée d'un trimestre.

**Le tirage de la panne** (`Cr.tirer`). Chaque constructeur a ses propres dés : on garde le plus grand de log(part) + un tirage de
Gumbel, ce qui donne à chacun exactement sa part de risque. Avant, un seul dé parcourait la liste rangée du plus exposé au moins exposé :
deux risques qui s'échangeaient leur rang faisaient changer la crise de maison. `crises[].part` garde le risque couru ce jour-là.
`Cr.en_vue` : deux ans avant la première date possible, et tant que la panne n'est pas passée.

**La remplaçante** (`conception.remplacer(m)`). Carrosserie, moteur, finition, équipements, ligne et prix de la voiture ; nom de la
génération suivante ; bandeau permanent. Le lien tient au nom (`releve`) et à la carrosserie.

**La prévision de la gamme** dit ce qu'elle ne compte pas. `Dc.croissance` : la croissance habituelle des acheteurs de la ville, dessinée
en contour. Trait rouge : `E.break_even` rapporté aux ventes de chaque voiture.

**Les réussites** (`jeu/triomphes.gd`) : huit sujets, une page au plus tous les trois trimestres, mémoire dans `Jeu.records`
(« triomphe:… », sous le nom d'origine de la voiture : un restylage ne la fait pas recommencer). Aucun effet sur les comptes.

**Noms.** Une voiture dont le nom d'origine finit par un chiffre romain prend « phase II » à son restylage (« Junior II phase II »).

**L'assemblée** : `Jeu._assemblee` rend un compte chaque décembre à partir de 1961, versement ou non ; `principal.mot_assemblee` le raconte.
