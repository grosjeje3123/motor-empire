# Planche 1 du centre-ville : immeubles mitoyens

Source : `outils/batiments/planche_centre_1.png` (planche GPT, 6 immeubles × 2 vues).
Sprites : `assets/batiments/centre_a1..a6.png` (vue côté rue), `centre_b1..b6.png` (vue côté cour).

## Redressement
La planche n'est pas dessinée dans notre projection : la base de la façade monte d'environ 0,35
(≈ 19°) et celle du pignon d'environ 0,75 à 0,88 (≈ 38°), au lieu de 0,63 des deux côtés.
Chaque sprite est corrigé par une transformation qui garde les verticales :
x' = x, y' = c·x + b·y, avec b = 2K / (sa + sb) et c = b·(sb − sa) / 2 (K = 0,63).
Le coin avant au sol est mesuré sur le contour (droites ajustées sur les bases ; pour les vues
arrière à annexe, pente de façade fixée à 0,352 et coin trouvé par la base dominante).
Scripts : `decoupe.py` → `mesure.py` → `mesure2.py` → `sprites.py`.

## Composition (`ville.gd`, `_ilot_ferme`)
- Quatre rangées par îlot : devant et à droite en vues « a », derrière et à gauche en vues « b » ;
  les rangées orientées selon v utilisent les dessins en miroir, légèrement assombris (la lumière
  du dessin vient de la gauche).
- Chaque rangée est remplie par une suite d'immeubles tirée au sort (graine de la parcelle),
  mise à l'échelle commune entre 0,9 et 1,1 pour tomber juste ; jamais deux fois le même côte à
  côte, boulangerie rare.
- Échelle : `ECHELLE_CENTRE = 0.55` (un étage ≈ un étage des corons).
- Cour : un à trois arbres.

## Limites connues
- Les angles d'îlot montrent un pignon aveugle : il manque le café / immeuble d'angle (planche 2).
- Mairie et étals du marché restent des volumes provisoires (planche 2).
- Pas d'ombre portée au sol pour ces sprites.

Moteur économique et carte officielle inchangés (vérifiés octet par octet).

# Planche 2 : bâtiments emblématiques

Source : `outils/batiments/planche2/planche.png`. Sprites : `assets/batiments/` (eglise, mairie, halle,
cafe_angle, immeuble_angle, angle_artdeco, banque, poste = centre_a7, monument).
Même redressement que la planche 1, pente mesurée bâtiment par bâtiment (de 0,19/0,74 à 0,50/0,54 :
GPT n'a pas tenu l'angle symétrique demandé). Café : base cachée par la terrasse, coin relevé à la main.
L'étirement vertical va de ×1,18 à ×1,54 : les bâtiments d'angle paraissent un peu élancés.

Placement :
- hôtel de ville sur la case `mairie_place`, façade vers la place (×0,95) ;
- place du marché : halle (×0,8) et monument aux morts (×0,5) ;
- église (×1,0) sur un îlot du centre proche de la mairie (décor « eglise », parvis pavé) ;
- angle avant de 65 % des îlots du centre : café, immeuble d'angle, banque (2 max), magasin Art déco (2 max) ;
- bureau de poste : une seule fois, dans une rangée de façades.
La concession Art déco de la planche n'est pas utilisée comme concession : celle du jeu (vitrine,
voiture exposée, plateau tournant) est plus réussie ; elle sert de magasin d'angle.

# Planche des véhicules de ville

Source : `outils/vehicules/planche.png`, découpe `outils/vehicules/decoupe.py` → `assets/vehicules/`.
La planche mélange les échelles (camionnettes minuscules, camions énormes) : chaque véhicule est remis
à l'échelle des voitures du jeu d'après sa longueur réelle (camionnette 4 m, camions 6 à 6,5 m,
autobus 9,5 m, triporteur réduit), sur une toile centrée comme les voitures (`Ville.VOITURE`).
Pas de redressement d'angle : à cette taille, l'écart ne se voit pas.

Circulation (`jeu/carte.gd`) : 15 % des véhicules d'un quartier sont des véhicules de ville choisis
selon le quartier (livraisons et autobus au centre, camions en zone industrielle, laitier chez les
pavillons…) ; avant les premières ventes, deux au plus par quartier. Sur la nationale, 30 % de camions
et d'autocars. Ils ne sont pas vendus par les constructeurs : le parc des marques reste celui du marché.
Contrôle d'échelle : `essai_ville.tscn -- --vehicules --capture=dossier`.

# Planche 3 : quartier bourgeois et station balnéaire

Source : `outils/batiments/planche3/planche.png` (la planche « vue de dessus » ; l'autre, presque de face,
aurait demandé un étirement de plus de ×2). Vue cette fois plus plongeante que la nôtre (pentes ≈ 0,77 à
0,83) : le redressement tasse les bâtiments d'environ 20 %. Coins relevés à la main pour la villa
normande et le chalet (débords de toit, véranda).

- Quartier bourgeois : une ou deux villas par îlot (maison de maître, villa néo-flamande, hôtel particulier,
  villa normande), échelle 0,75, côte à côte à l'écran, en miroir une fois sur deux, arbres hors emprises.
- Villas balnéaires : villa normande, villa à tourelle, chalet, villa Art déco, échelle 0,7.
- Front de mer : deux grands hôtels par îlot, façade et marquise vers la mer ; le casino sur l'îlot du
  milieu de la promenade ; une petite villa à l'arrière une fois sur deux.

# Planche 4 : corons — reprojection par faces

Source : `outils/batiments/corons/planche.png`. GPT a dessiné presque de face (azimut ≈ 25-30°, élévation
≈ 20°) : le simple cisaillement des planches précédentes aurait étiré les maisons de 45 % en hauteur.
`reprojeter.py` modélise chaque maison comme une boîte (façade W, profondeur D, mur H) coiffée d'un toit à
deux pans parallèle à la façade (pente mesurée au faîtage), déduit la caméra de GPT des deux pentes de base
(tan φ = √(sa/sb), sin e = √(sa·sb)), et renvoie chaque face plane dans notre caméra (45°, sin e = 0,63) par
l'affine exacte de son plan : façade et pignon ancrés au coin au sol, pan de toit ancré à l'égout. Les
affines coïncident sur les arêtes communes, il n'y a pas de couture. Résultat : vraies proportions.
Cette méthode pourra resservir pour les planches 1 à 3 (toits à deux pans ou mansardés).

Composition (`_corons`) : deux rangées dos à dos par îlot, façades sur les deux rues opposées (selon u,
ou selon v en miroir une fois sur trois) ; maisons tirées au sort (simple, jumelles, années 1920,
contremaître ; estaminet et épicerie rares, un au plus par rangée) ; potagers en bandes au sol entre les
rangées (`sol.gd`, `_potagers`), parfois un arbre fruitier. Échelle 0,6. Le dessin d'îlot entier n'est plus
utilisé pour le quartier ouvrier.

# Planches 5 et 6 : industrie, gare, campagne

Sources : `outils/batiments/industrie/` et `outils/batiments/paysage/`, redressement `outils/batiments/redresser.py`
(cisaillement ; coins relevés à la main quand un quai, du charbon ou une clôture cachent la base ; objets ronds
— terril, moulin, châteaux d'eau, calvaire, garde-barrière — non redressés ; église de village et chevalement
laissés tels quels, l'étirement aurait été de ×1,5).

- Usines (`USINE_PLAN`) : halls à sheds et bureaux au 1er stade, atelier d'emboutissage au 2e, chaufferie,
  château d'eau et parc de voitures neuves au 3e (capacité ≤ 150, ≤ 300, au-delà). `regler_usine` garde la
  même interface pour `carte.gd` ; sans usine, le 1er stade s'affiche en transparence.
- Zone industrielle : ateliers (emboutissage + chaufferie ou château d'eau), entrepôts, dépôts.
- Gare (îlot `gare`) : bâtiment des voyageurs et halle aux marchandises le long des voies, côté rue, dépôt,
  parvis planté. L'étiquette devient « Gare ».
- Campagne : fermes au carré ; fosse de mine et terril sur la case libre la plus proche des corons ; église
  de village, calvaire et château d'eau sur la case la plus éloignée de la ville ; un moulin ; maison de
  garde-barrière au croisement de la voie ferrée et d'une route redessinée, s'il existe.

# Planche 7 : modules de gare et d'usine, et harmonisation des échelles

Échelle de référence : un îlot ≈ 27,6 m (la voiture de 4 m fait 0,145 îlot ; les voitures restent volontairement
grossies pour la lisibilité). Les modules sont posés à leur longueur réelle (`_echelle_m`), reprojetés en deux
pièces (`outils/batiments/reproj2.py` : affine de la face gauche à gauche de l'arête du coin, de la face droite
à droite), ce qui rend leur vraie profondeur aux dessins vus presque de face (halle de 12 × 37 m).

- Gare de ville (≈ 48 m) : pavillon, aile, corps central, aile, pavillon le long des voies, parvis planté ;
  halle aux marchandises de l'autre côté des voies si la place le permet.
- Usine : tête de halle à horloge, une à trois travées à sheds selon le stade, pignon de brique au bout ;
  bureaux Art déco ; cheminée de 35 m dès le 2e stade ; chaufferie, parc de voitures neuves et pont roulant au 3e.
- Hauteurs d'étage comparées sur une planche de gabarits : entrepôts, ateliers et hôtel de ville étaient
  gonflés de ×1,6 à ×2 (ramenés), villas et grands hôtels un peu petits (agrandis), église +40 %.
  Les cases industrielles reçoivent désormais trois ou quatre bâtiments à leur vraie taille.

# Paysagisme et parkings

`ville.amenagements` : allées, pelouses tondues en bandes, parterres à broderie de buis fleuris, haies
taillées, parvis pavés, parkings tracés — dessinés au sol (`sol.gd`, `_amenagement`).
- Hôtel de ville : cour d'honneur pavée, jardin à la française derrière (allée centrale, deux parterres),
  parterres latéraux, haie de ceinture, arbustes taillés (arbres réduits) ; tout le plan tourne si la place
  est du côté +u.
- Église : reculée sur sa case, parvis pavé, allées de ceinture, pelouses, haies, arbustes. Église de
  village : petit enclos.
- Parkings (`_parking`) : place du marché (une rangée), gare (deux rangées devant le parvis).
  `ville.stationnements` liste les places ; `carte.gd` (`_garer`) les remplit à chaque trimestre avec des
  voitures tirées du parc roulant du quartier, comme la circulation : vides avant les premières ventes,
  de plus en plus pleins avec le parc. En démonstration, voitures au hasard.

# Ville vivante : circulation et piétons

- `jeu/circulation.gd` : trajets continus de carrefour en carrefour dans les rues bordées par la ville
  (on ne part plus vers la campagne), virages arrondis sur la voie de droite, accélération et freinage,
  ralentissement dans les virages, distance de sécurité, arrêt quand une voiture traverse déjà le carrefour.
  Les dessins de voitures sont vus de l'avant : on ne roule que vers le bas de l'écran (+u, +v). Des vues
  arrière ou des rendus 3D ouvriraient les deux autres sens.
- Piétons : silhouettes 3D des années 1950 (8 modèles : feutre, béret, casquette, foulard, cabas, enfant)
  rendues par `outils/pietons/rendre_pietons.gd` — caméra orthographique à l'angle de la carte, lumière du
  haut à gauche, 8 directions × 8 images de marche (`assets/pietons/`). `jeu/pietons.gd` : environ
  650 promeneurs sur les trottoirs (tournent au coin du pâté, traversent, s'arrêtent devant une vitrine),
  flâneurs sur la place, les parvis et la digue. Taille réelle ×1,4. Masqués quand on dézoome.
- Film de contrôle : `godot --fixed-fps 15 -- --capture=dossier --film` (place, gare, digue).

# Véhicules 3D : premier essai (Minerva berline)

Modèle : `outils/vehicules3d/modeles/minerva_berline.glb` (export Blender, mètres, avant vers -X, matériaux
nommés : « Tôle … » pour la carrosserie). Rendu : `outils/vehicules3d/rendre_vehicules.gd` — caméra
orthographique à l'angle de la carte, soleil du haut à gauche, ciel doux pour les reflets, ombre de contact,
16 directions en planche 4 × 4 de 384 px (`assets/voitures3d/`), 82 px/m pour tomber à la taille des dessins.
`--peinture=#rrggbb` repeint les matériaux « Tôle » (teinte accordée au dessin validé : #6b7066).
En jeu : si `assets/voitures3d/<nom>.png` existe, la voiture roule dans les deux sens et tourne dans les quatre
directions (16 vues) ; sinon, dessin vu de l'avant, vers le bas de l'écran seulement. Parkings : vues 3D en épi.
Film d'essai : `-- --capture=dossier --film --berlines` (une voiture sur deux remplacée par la berline 3D).

# Flotte 1950 en 3D (18 véhicules)

Modèles paramétriques Blender (`outils/vehicules3d/modeles/*.glb`, sources .blend et script dans le pack
« Motor_Empire_Flotte_1950_Complet » fourni à part). Rendu par `outils/vehicules3d/rendre_vehicules.gd`
(82 px/m, case agrandie automatiquement pour les camions et l'autobus, centre au sol 36 px sous le centre de la
case) ; lot complet : `/home/claude/gen/rendre_flotte.sh` → `assets/voitures3d/` (marques : même nom que le dessin ;
véhicules de ville : sans le préfixe `utilitaire_`). Seule la berline Minerva est repeinte (#6b7066).
Toute la circulation (ville et campagne) et les parkings utilisent les rendus 3D : deux sens, quatre directions,
virages lissés en 16 vues. Les dessins 2D restent pour les icônes, le catalogue et les voitures de démonstration.
Circulation : priorité au véhicule le plus engagé dans le carrefour, attente maximale 3 s (pas d'interblocage),
distance de sécurité limitée aux véhicules de même sens sur la même file.
réduction : planches 3D divisées par 2 (Lanczos) après rendu ; sp.scale ×2 dans carte.gd
- Plan de la ville : outils/plan_ville.gd (vue de dessus du sol de la carte officielle, îlots par quartier, repères, échelle).

# Cimetière (îlot entier)

Source : `outils/batiments/cimetiere/source.png` (dessin GPT d'un îlot complet, fond blanc). `decoupe.py` retire le
fond relié au bord, mesure les deux bases du mur près de la pointe avant (pentes 0,774 et 0,745 ; le portail creuse
le mur de droite plus loin, d'où l'ajustement limité au début de chaque côté), redresse à 0,63 des deux côtés
(verticales gardées) et réduit pour que le losange fasse 640 px. Sprite : `assets/plaques/cimetiere.png`, ancre à la
pointe avant. Placement (`ville.gd`, `_reperes_campagne`) : le champ libre le plus proche du centre, 90 % de la case,
pelouse dessous. Choisi après la mine, le village et le moulin : leurs places ne changent pas.
