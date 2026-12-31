extends Node2D
## Rendu d'une ville générée (JSON du générateur de villes) avec les tuiles du jeu.
##
## La ville est une grille d'îlots séparés par des rues. Le sol (herbe, campagne, eau, trottoirs,
## rues) est dessiné en vectoriel dans le repère du plan, projeté en isométrique ; les îlots, usines,
## concessions, bosquets et voitures sont des images posées par-dessus et triées par profondeur.
## Ce fichier ne dépend pas du moteur économique.

const L := 685.0                      # largeur à l'écran d'un îlot (pixels des dessins d'îlots)
const K := 0.63                       # rapport hauteur / largeur du losange
const RUE := 0.22                     # chaussée, en côtés d'îlot
const TROT := 0.055                   # trottoir
const PAS := 1.0 + RUE + 2.0 * TROT   # d'un îlot au suivant

const QUARTIERS := ["ouvrier", "residentiel", "bourgeois", "centre", "industriel", "touristique"]
const NOMS := {"ouvrier": "Quartier ouvrier", "residentiel": "Pavillons", "bourgeois": "Quartier bourgeois",
		"centre": "Centre-ville", "industriel": "Zone industrielle", "touristique": "Front de mer"}
const FAMILLES := ["ouvrier", "pavillons", "bourgeois", "centre", "industriel", "touristique", "campagne", "parc", "gare"]
const SOUS_TYPES := ["champ", "pre", "ferme", "bois"]
const TAILLES := [[1, 1], [1, 2], [2, 1], [2, 2], [2, 3], [3, 2], [3, 3]]

## Dessins d'îlots disponibles : pointe basse du losange dans l'image.
const ILOTS := {
	"ouvrier": {"tex": "res://assets/ilots/ouvrier.png", "bas": Vector2(354, 646)},
	"pavillons": {"tex": "res://assets/ilots/pavillons.png", "bas": Vector2(346, 658)},
	"industriel": {"tex": "res://assets/ilots/industriel.png", "bas": Vector2(332, 652)},
}
## Familles sans dessin : volume de maquette (couleur, hauteur en côtés d'îlot).
const MAQUETTES := {
	"centre": [Color("cec4b0"), 0.30], "bourgeois": [Color("bec4c8"), 0.17], "touristique": [Color("e8e2d4"), 0.15],
}
const USINE := {"tex": "res://assets/plaques/usine.png", "bas": Vector2(471, 876), "echelle": 1.3}
const CONC := {"tex": "res://assets/plaques/concession.png", "ancre": Vector2(319.5, 378.7), "echelle": 0.63,
		"voiture": Vector2(331.7, 387.9), "echelle_voiture": 0.341 * 1280.0 / 384.0 * 640.0 / 1254.0}
const VITRE := [Vector2(395, 590), Vector2(850, 545), Vector2(1150, 470), Vector2(1165, 730), Vector2(1000, 870),
		Vector2(790, 905), Vector2(395, 855)]
## 0.16a2 : la concession change d'époque. Même terrain, même socle, même plateau : seuls le dessin, le calque de la
## marque, la vitre et l'enseigne diffèrent. En 1965 et 1973, l'enseigne est un caisson clair, aux lettres de la marque.
const CONC_EPOQUES := {
	1950: {"tex": "res://assets/plaques/concession.png", "marque": "res://assets/plaques/concession_marque.png"},
	1965: {"tex": "res://assets/plaques/concession_1965.png", "marque": "res://assets/plaques/concession_1965_marque.png",
		"enseigne": {"centre": Vector2(447.4, 231.2), "dir": Vector2(0.957, -0.289), "demi_l": 72.0, "demi_h": 15.0},
		"vitre": [Vector2(390, 605), Vector2(480, 632), Vector2(640, 636), Vector2(850, 585), Vector2(1155, 485), Vector2(1155, 690),
			Vector2(1000, 860), Vector2(850, 832), Vector2(730, 868), Vector2(560, 876), Vector2(390, 828)]},
	1973: {"tex": "res://assets/plaques/concession_1973.png", "marque": "res://assets/plaques/concession_1973_marque.png",
		"enseigne": {"centre": Vector2(441.6, 234.5), "dir": Vector2(0.963, -0.271), "demi_l": 82.0, "demi_h": 15.0},
		"vitre": [Vector2(380, 595), Vector2(484, 622), Vector2(845, 545), Vector2(1148, 450), Vector2(1148, 710), Vector2(940, 800),
			Vector2(845, 815), Vector2(760, 852), Vector2(645, 878), Vector2(484, 880), Vector2(380, 832)]},
}
const BOSQUET_BAS := Vector2(485.5, 834.0)
## Cimetière : pointe avant du mur dans le dessin ; le losange y fait 640 px, on lui donne 90 % d'un îlot.
const CIMETIERE := {"ancre": Vector2(313.1, 502.2), "echelle": 0.9 * 685.0 / 640.0}
const VOITURE := 0.145 * 0.62 * L / 300.0    # une voiture de 4 m fait 300 px dans son image ; ×0,62 (0.9a9) : à l'échelle des maisons
## 0.15a4 : une seule échelle pour tout ce qui roule. Un îlot fait 28 m de côté (une place de parking 2,8 m, une chaussée
## 6,2 m) ; les véhicules sont grossis de 1,42 comme les passants (jeu/pietons.gd), pour rester lisibles. Avant, les
## voitures l'étaient de 1,94 et les camions de 0,97 : un autobus passait pour plus court qu'une berline.
const PX_M := L * 0.70711 / 28.0
const GROSSI := 1.42


## L'échelle d'un rendu 3D à px pixels par mètre.
static func echelle_vehicule(px: float) -> float:
	return PX_M * GROSSI / px


## Immeubles mitoyens du centre (planche 1) : ancre = coin au sol avant, puis largeurs au sol en pixels de l'image
## (face gauche = façade ou arrière, face droite = pignon). « a » = vue côté rue, « b » = vue côté cour.
const CENTRE := {
	"a1": [Vector2(140.1, 414.1), 138.1, 100.9],
	"a2": [Vector2(149.0, 444.0), 147.0, 94.0],
	"a3": [Vector2(161.4, 447.5), 159.4, 105.6],
	"a4": [Vector2(186.1, 441.9), 184.1, 80.9],
	"a5": [Vector2(179.5, 440.3), 177.5, 81.5],
	"a6": [Vector2(202.1, 468.4), 200.1, 97.9],
	"b1": [Vector2(117.2, 375.4), 115.2, 113.8],
	"b2": [Vector2(134.1, 442.4), 132.1, 104.9],
	"b3": [Vector2(119.6, 465.4), 117.6, 122.4],
	"b4": [Vector2(174.4, 451.2), 172.4, 94.6],
	"b5": [Vector2(153.9, 454.5), 151.9, 104.1],
	"b6": [Vector2(175.7, 473.1), 173.7, 114.3],
	"a7": [Vector2(220.1, 478.5), 218.1, 74.9],     # bureau de poste (planche 2), une seule fois
	# 0.14a3 : les immeubles neufs de la décennie (outils/epoque/batiments.py), pour les îlots bâtis en cours de partie
	"r1": [Vector2(153.6, 416.7), 151.9, 94.9],       # Reconstruction, brique et bandeaux de béton, toit de zinc
	"r2": [Vector2(188.3, 454.5), 186.6, 102.4],       # logements sociaux, enduit clair, toit plat
	"r3": [Vector2(226.5, 499.3), 224.0, 97.5],       # barre à balcons filants
	"r4": [Vector2(156.4, 388.2), 154.4, 109.1],
	"r5": [Vector2(168.0, 384.5), 165.7, 91.2],
	"r6": [Vector2(201.1, 438.4), 198.4, 105.2],
	# 0.15a1 (outils/epoque/batiments.py, planche de 1960–1975) : les immeubles des années 60 et 70
	"m1": [Vector2(127.9, 478.5), 125.7, 260.6],       # barre de cinq niveaux, pignon sur rue (cités seulement : elle est profonde)
	"m2": [Vector2(192.0, 628.0), 190.2, 118.8],       # tour de neuf niveaux
	"m3": [Vector2(202.2, 460.4), 199.7, 124.8],       # résidence à balcons filants
	"m4": [Vector2(191.6, 395.7), 190.2, 118.8],       # bureaux, mur-rideau de verre
	"m5": [Vector2(171.6, 325.3), 171.1, 107.0],       # petit immeuble, commerces au rez-de-chaussée
}
const ECHELLE_CENTRE := 0.6
## Maisons de corons (planche 4, reprojetées par faces) : ancre = coin avant au sol, largeurs au sol en pixels.
## « a » côté rue, « b » côté jardin. 1 simple, 2 jumelles, 3 années 1920, 4 estaminet, 5 épicerie, 6 contremaître.
const CORONS := {
	"coron_a1": [Vector2(99.4, 325.6), 98.7, 156.0],
	"coron_a2": [Vector2(181.0, 396.9), 180.9, 153.4],
	"coron_a3": [Vector2(105.3, 340.1), 104.6, 165.1],
	"coron_a4": [Vector2(171.4, 392.9), 171.6, 156.5],
	"coron_a5": [Vector2(123.0, 371.3), 122.9, 166.6],
	"coron_a6": [Vector2(162.0, 410.9), 161.2, 164.0],
	"coron_b1": [Vector2(98.3, 345.4), 98.4, 176.9],
	"coron_b2": [Vector2(171.1, 406.8), 170.7, 181.5],
	"coron_b3": [Vector2(105.4, 365.2), 105.0, 194.1],
	"coron_b4": [Vector2(164.4, 406.3), 163.8, 199.2],
	"coron_b5": [Vector2(125.3, 375.1), 125.3, 178.0],
	"coron_b6": [Vector2(177.4, 416.5), 176.9, 157.1],
}
const ECHELLE_CORONS := 0.6
## Bâtiments emblématiques (planche 2) : ancre = coin avant au sol, largeurs au sol en pixels (face gauche, face droite).
const MONUMENTS := {
	"recon_angle": [Vector2(134.2, 377.4), 132.2, 125.3],        # 0.14a3 : immeubles d'angle de la Reconstruction
	"recon_angle_b": [Vector2(147.4, 371.6), 144.8, 102.4],
	"eglise": [Vector2(134.1, 649.5), 132.1, 173.9],
	"mairie": [Vector2(210.0, 648.5), 208.0, 69.0],
	"halle": [Vector2(157.8, 466.4), 155.8, 170.2],
	"cafe_angle": [Vector2(184.8, 665.8), 182.8, 126.2],
	"immeuble_angle": [Vector2(148.3, 679.6), 146.3, 141.7],
	"banque": [Vector2(225.6, 595.0), 223.6, 92.4],
	"poste": [Vector2(220.1, 478.5), 218.1, 74.9],
	"monument": [Vector2(145.0, 514.8), 143.0, 135.0],
	"angle_artdeco": [Vector2(166.6, 430.6), 164.6, 158.4],
	# planche 3 : quartiers bourgeois et balnéaire
	"villa_maitre": [Vector2(176.0, 365.0), 174.0, 136.0],
	"villa_flamande": [Vector2(149.1, 365.7), 147.1, 151.9],
	"hotel_particulier": [Vector2(159.8, 387.6), 157.8, 159.2],
	"villa_normande": [Vector2(166.0, 308.3), 142.0, 124.0],
	"villa_balneaire": [Vector2(168.5, 370.4), 166.5, 147.5],
	"chalet": [Vector2(190.0, 277.1), 160.0, 98.0],
	"villa_artdeco": [Vector2(158.0, 364.6), 156.0, 151.0],
	"grand_hotel": [Vector2(170.0, 436.9), 168.0, 153.0],
	"casino": [Vector2(159.5, 351.9), 157.5, 157.5],
	# planches 5 et 6 : industrie, gare, campagne
	"usine_sheds": [Vector2(137.4, 388.5), 135.4, 191.6],
	"usine_bureaux": [Vector2(176.0, 399.3), 174.0, 105.0],
	"usine_emboutissage": [Vector2(176.7, 364.9), 174.7, 146.3],
	"entrepot": [Vector2(142.0, 396.4), 140.0, 182.0],
	"depot": [Vector2(151.0, 307.4), 149.0, 149.0],
	"gare_marchandises": [Vector2(115.1, 336.3), 113.1, 219.9],
	"chateau_eau_usine": [Vector2(85.5, 329.8), 83.5, 83.5],
	"chaufferie": [Vector2(128.0, 477.7), 126.0, 113.0],
	"parc_voitures": [Vector2(167.0, 221.8), 165.0, 172.0],
	"gare_voyageurs": [Vector2(142.4, 388.4), 140.4, 184.6],
	"ferme_carre": [Vector2(112.8, 379.4), 110.8, 216.2],
	"chevalement": [Vector2(225.6, 450.5), 223.6, 92.4],
	"terril": [Vector2(169.5, 257.6), 167.5, 167.5],
	"moulin": [Vector2(154.5, 390.0), 152.5, 152.5],
	"eglise_village": [Vector2(148.8, 463.0), 146.8, 164.2],
	"garde_barriere": [Vector2(127.5, 330.2), 125.5, 125.5],
	"chateau_eau_village": [Vector2(97.0, 438.0), 95.0, 95.0],
	"calvaire": [Vector2(159.0, 342.3), 157.0, 157.0],
	# planche 7 : modules de gare et d'usine
	"gare_centre": [Vector2(178.1, 324.0), 177.4, 141.2],
	"gare_aile": [Vector2(148.1, 264.8), 179.0, 162.8],
	"gare_pavillon": [Vector2(122.8, 313.5), 122.7, 145.9],
	"halle_travee": [Vector2(100.4, 315.3), 100.0, 309.0],
	"halle_pignon": [Vector2(110.2, 318.2), 110.3, 289.3],
	"halle_tete": [Vector2(134.2, 403.6), 133.6, 478.7],
	"cheminee": [Vector2(117.0, 457.9), 115.0, 115.0],
	"pont_roulant": [Vector2(232.1, 339.1), 230.1, 100.9],
}
## 0.16a2 : l'usine modernisée (planche GPT de 1969, outils/batiments/usine_70/decouper.py). Les modules <nom>_70 ont
## l'emprise des anciens ; ici, la marge ajoutée à gauche et en haut de leur image (auvent, extracteurs, haubans).
const USINE_70 := {
	"halle_tete": Vector2(17, 2), "halle_travee": Vector2(2, 3), "halle_pignon": Vector2(3, 5),
	"usine_bureaux": Vector2(0, 0), "chaufferie": Vector2(1, 0), "cheminee": Vector2(7, 10),
}
const CORPS := ["berline", "break", "coupe", "citadine", "utilitaire"]
## 0.10a3 : bâtiments des interlocuteurs (planche GPT redressée, outils/batiments/interlocuteurs/redresser.py), posés à
## l'angle avant d'un îlot du centre à la place d'un bâtiment d'angle : ancre = coin avant au sol, largeurs au sol.
const LIEUX := {
	"avocat": [Vector2(309.7, 575.1), 307.5, 174.9],
	"journal": [Vector2(324.3, 539.8), 321.6, 157.1],
	"agence_reclame": [Vector2(231.7, 537.3), 229.7, 143.6],
	"detective": [Vector2(222.3, 544.2), 220.1, 137.6],
	"syndicats": [Vector2(346.9, 584.8), 344.3, 129.1],
}
## 0.10a11 : équipements de quartier (planche GPT redressée, outils/batiments/equipements/redresser.py), posés comme
## les bâtiments des interlocuteurs ; le dernier nombre est la taille relative à un café d'angle.
const EQUIPEMENTS := {
	"cinema": [Vector2(40.0, 484.2), 38.0, 342.0, 1.1],
	"kiosque": [Vector2(153.0, 395.0), 153.0, 153.0, 0.38],
	"caserne": [Vector2(255.0, 460.2), 253.0, 178.0, 1.15],
	"ecole": [Vector2(227.0, 440.2), 225.0, 249.0, 1.3],
	"garage": [Vector2(139.0, 381.0), 137.0, 282.0, 1.0],
	"station_service": [Vector2(96.0, 312.7), 94.0, 315.0, 1.0],
	# 0.14a3 (outils/epoque/batiments.py) : quatre commerces de 1950 qui se modernisent (equip_<nom>_1960.png, même
	# emprise ; jeu/vieillir.gd), puis les commerces et services nouveaux, posés sur les îlots bâtis en cours de partie
	"cafe": [Vector2(112.4, 288.7), 110.4, 73.3, 0.68],
	"boulangerie": [Vector2(106.1, 292.5), 104.4, 65.3, 0.63],
	"epicerie": [Vector2(124.6, 324.4), 122.7, 76.7, 0.75],
	"atelier": [Vector2(96.6, 173.6), 94.8, 59.2, 0.57],
	"radio": [Vector2(117.1, 304.3), 115.3, 72.0, 0.70],
	"cine": [Vector2(172.0, 342.9), 170.4, 106.5, 0.90],
	"libre_service": [Vector2(120.9, 216.6), 119.2, 74.5, 0.63],
	"station_moderne": [Vector2(112.2, 154.5), 110.7, 69.2, 0.58],
	"poste": [Vector2(142.1, 292.5), 139.7, 87.3, 0.73],
	"cafe_tabac": [Vector2(138.9, 321.9), 137.3, 85.8, 0.83],
	"groupe_scolaire": [Vector2(204.9, 280.2), 203.3, 127.1, 1.07],
	# 0.15a1 : les commerces et services de 1960–1975
	"supermarche": [Vector2(192.4, 264.6), 190.2, 118.8, 1.00],
	"station_70": [Vector2(173.5, 234.9), 171.1, 107.0, 0.90],
	"college": [Vector2(214.2, 324.5), 211.7, 128.2, 1.10],
	"agence_bancaire": [Vector2(154.0, 233.4), 152.1, 95.1, 0.80],
	"pharmacie": [Vector2(145.1, 318.2), 142.6, 89.1, 0.75],
	"mjc": [Vector2(153.9, 197.0), 152.1, 95.1, 0.80],
}
## Les ancres des mêmes commerces en 1960 (l'image n'a pas tout à fait la même taille : store, antenne).
const EQUIPEMENTS_1960 := {"cafe": Vector2(110.2, 308.7), "boulangerie": Vector2(107.1, 291.5), "epicerie": Vector2(125.1, 323.5), "atelier": Vector2(96.0, 174.1)}
## … et en 1975 (0.15a1 : la planche des quatre commerces redessinés, ramenés à la même emprise).
const EQUIPEMENTS_1975 := {"cafe": Vector2(112.4, 308.1), "boulangerie": Vector2(106.2, 284.7), "epicerie": Vector2(124.3, 320.0), "atelier": Vector2(96.2, 159.7)}
## 0.10a12 : le circuit d'essai (planche GPT, outils/batiments/circuit/decouper.py) : ancre = coin avant au sol, largeurs
## au sol des faces gauche et droite ; le portail est vu de face (ancre au milieu du pied, largeur totale).
const CIRCUIT := {
	"tribune": [Vector2(93.0, 331.2), 93.0, 241.0],
	"tour": [Vector2(91.0, 323.1), 97.0, 82.0],
	"portail": [Vector2(103.0, 124.0), 212.0, 0.0],
}
const ECHELLE_CIRCUIT := 0.78     # pixels de la ville par pixel de la planche (le terrain de GPT = un îlot ; bâtiments × 1,7)
const PISTE_LARGEUR := 0.24       # ≈ 6,6 m
## Qui reçoit dans chaque bâtiment (jeu/personnages.gd).
const PERSO_LIEU := {"avocat": "avocat", "journal": "journaliste", "agence_reclame": "publicitaire", "detective": "detective",
		"syndicats": "delegue"}

const SHADER_RIVAL := """
shader_type canvas_item;
uniform bool prune = false;     // Adler : prune ; sinon Montclair : bleu
void fragment() {
	vec4 c = COLOR;
	float rouge = smoothstep(1.25, 1.6, c.r / max(c.g, 0.02)) * (1.0 - smoothstep(0.06, 0.14, abs(c.g - c.b)));
	vec3 teinte = prune ? vec3(c.r * 0.72, c.g * 1.0, c.r * 0.58) : vec3(c.b * 0.9, c.g * 1.05, c.r * 1.05);
	COLOR = vec4(mix(c.rgb, teinte, rouge), c.a);
}
"""

var carte := {}
var gw := 0
var gh := 0
var parcelles: Array = []         # îlots bâtis et terrains
var campagne: Array = []
var voies: Array = []             # [{"a": Vector2i, "b": Vector2i, "route": bool}]
var urbain := {}                  # Vector2i -> parcelle
var lieux_cases := {}             # 0.10a3 : case -> bâtiment d'interlocuteur (LIEUX) posé à son angle
var equip_cases := {}             # 0.10a11 : case -> équipement de quartier (EQUIPEMENTS) posé à son angle
## 0.14a3 : l'époque de l'îlot qu'on pose. "" : la ville d'avant-guerre (toute la ville de 1950). "reconstruction" :
## un îlot bâti en cours de partie (jeu/croissance.gd) — immeubles de la Reconstruction, logements sociaux, barres.
var epoque_ilot := ""
var cite_en_cours := false           # 0.15a1 : on compose une cité de logements (la barre profonde y a sa place)
var circuit := {}                 # 0.10a12 : le circuit d'essai (parcelle, rectangle, piste, tribunes…), vide s'il n'a pas de place
var lieux := {}                   # 0.10a3 : personnage -> son bâtiment (Sprite2D) ; le maire, la mairie ; le banquier, la banque
var manques := {}                 # relevé des dessins manquants : libellé -> nombre
var sol: Node2D                  # sol vectoriel, net de près
var masque_champs: ImageTexture    # vue de loin : où sont les cultures (un genre par niveau de gris)
var sol_cuit: Sprite2D            # le même sol cuit en texture, lisse de loin
signal sol_pret
## 0.16a1 : monte d'un cran quand un bâtiment arrive ou change d'état (jeu/croissance.gd), jamais pour une voiture ou un
## passant : ceux qui recensent la ville (antennes, devantures) ne la relisent qu'alors.
var batis := 0


func _noter_objet(n: Node) -> void:
	if is_instance_valid(n) and n is Sprite2D and n.texture != null and n.texture.resource_path.begins_with("res://assets/batiments"):
		batis += 1


var objets: Node2D
var echelle_ecran := 0.0            # pixels dessinés par unité, quand la ville a sa propre fenêtre de rendu (jeu/rendu_ville.gd)
## 0.14a2 : les ombres portées. Chaque bâtiment jette sur le sol une ombre de la longueur de sa hauteur (profil du
## toit : assets/batiments/toits.json), chaque arbre celle de sa couronne. Elles sont cuites ensemble dans une seule
## texture, dans le repère du plan comme le sol : deux ombres qui se recouvrent n'en font qu'une, et l'écran n'a
## qu'un dessin de plus à faire. On recuit quand la ville change (îlot bâti, usine agrandie) ou quand le soleil
## change de hauteur (saison).
var ombres_portees := true          # réglage « Ombres » des options
var soleil := Vector2(0.976, 0.22) * 0.95   # l'ombre à l'écran, par pixel de hauteur : vers la droite, un peu vers le bas
var force_portees := 0.42           # opacité de l'ombre en plein soleil
var teinte_portees := Color(0.07, 0.08, 0.14)
var ombre_portee: Sprite2D
var portees_cuites := 0             # nombre de cuissons faites (contrôles)
var portees_comptees := 0           # nombre d'ombres dans la dernière
var portees_maillage_max := 0       # le plus long maillage (le premier : toute la ville), en millisecondes
var intervalle_ombres := 0.0        # secondes au moins entre deux cuissons (le film de la ville bâtit vingt îlots à la suite)
var _derniere_cuisson := -100000
var _portees_signe := 0             # ce qui a été cuit : le soleil, les îlots montrés, leurs dessins visibles
var portees_ms := [0, 0]            # durée de la dernière : [maillages, lecture et mise en texture], en millisecondes
signal ombres_cuites
var _groupes_portees: Array = []    # un par îlot : {"noeud" (son ombre de contact), "ombres", "arbres", "batis" (maillages), "vus"}
var _portees_attente: Array = []    # ["pied", coin, gauche, droite, bandes, dessin] ou ["rond", pied, rayon]
var _mat_cuisson: ShaderMaterial
var _portees_demandees := false
var _portees_en_cours := false
var _portees_octets := PackedByteArray()    # la même carte en petit, pour savoir si un point du plan est à l'ombre
var _portees_carte := Vector2i.ZERO
var _portees_res := 1.0
var _portees_origine := Vector2.ZERO
var _toits := {}                    # nom de l'image -> [largeur, hauteur, profil du toit]
var _force_montree := -1.0
var echelles                        # 0.11a4 : de loin, les dessins fixes passent par un atlas commun (ville/echelles.gd)
## 0.11a3 (patine) : les ombres de contact, entre le sol et les dessins. Un seul maillage pour toute la ville (un
## appel de dessin), plus un petit maillage par îlot sorti de terre en cours de partie (jeu/croissance.gd).
var ombres: Node2D
var _ombres_attente: Array = []   # [polygone du pied (PackedVector2Array), largeur du dégradé, opacité]
## Vrai pour la scène d'essai : concessions et voitures de démonstration. Le jeu met false et pose
## lui-même concessions et circulation d'après la partie.
var demo := true
var usines := {}                  # "usine_joueur" / "usine_rival" / "usine_rival_2" -> [[Sprite2D, stade], ...]
var terrains_usine := {}          # 0.15a5 : clé du terrain (regles_010.chaine.sites) -> parcelle prise à la campagne
var ateliers_usine := {}          # règles 0.10 : usage -> {atelier: Sprite2D}
var _courante := ""               # parcelle en cours de pose (pour retrouver la parcelle d'un dessin)
var _par_id := {}                 # id -> parcelle
var amenagements: Array = []       # [type, Rect2 dans le repère du plan, détail] : allées, pelouses, parterres, parkings…
var digues: Array = []            # tronçons de digue bordés par la ville (pour les promeneurs)
var obstacles: Array = []         # 0.10a18 : emprises au sol (Rect2 du plan) des bâtiments de la planche 2 et des arbres
                                  # des places : les flâneurs les contournent
var stationnements: Array = []     # places de parking : {"p": point du plan, "flip": voiture selon u ?, "q": quartier}
var potagers := {}                # case -> [Rect2 des jardins dans la case, rangées selon u ?]
var case_mine := Vector2i(-1, -1)      # fosse de mine et terril (pour les captures)
var case_cimetiere := Vector2i(-1, -1)
var case_banque := Vector2i(-1, -1)      # 0.18a2 : dans une ville sans mer, l'îlot qui porte la banque à coup sûr
var champ_de_foire: Array = []           # 0.18a2 : trois emplacements (Rect2) pour les manèges, dans un pré au bord de la ville
var rues_de_fete := {}                   # 0.18a2 : la plus belle ligne droite dans chaque sens, pour les cortèges (true : selon u)
var quais: Array = []                    # 0.18a2 : bords de rivière maçonnés [rive (-1 ou 1), du nœud x, au nœud x]
var _centres := {}
var _case_casino := Vector2i(-1, -1)
var _uniques := {}                # bâtiments limités en nombre : nom -> nombre posé
var decors := {}                  # case -> "place", "square", "jardin", "jardins", "terrain_vague" (îlot laissé sans bâtiment)
var ligne_cote := -1              # ligne de grille de la promenade (carte littorale), -1 sinon
var routes_rurales: Array = []    # tracés (repère du plan) des routes de sortie redessinées en courbes, du bord vers la ville
var aretes_remplacees := {}       # voies rurales que ces courbes remplacent : "x,y|x,y" -> true
var rail := PackedVector2Array()  # voie ferrée, de la gare au bord de la carte
var voies_gare: Array = []        # voies de garage dans la cour de la gare
var rail_v := -1.0                # hauteur (v) des voies dans la cour de la gare
var chemins: Array = []           # chemins de terre des fermes
var _noeuds_routes := {}          # nœuds de grille touchés par une voie dessinée droite
var _mat_rival: ShaderMaterial
var _mat_adler: ShaderMaterial
var _rng := RandomNumberGenerator.new()


## Largeurs des voies, en côtés d'îlot (un îlot ≈ 18 m) : écart entre les trottoirs des deux îlots voisins,
## chaussée, et décalage de la chaussée (la promenade laisse sa largeur côté mer aux piétons).
const VOIES := {
	"boulevard": {"ecart": 0.60, "chaussee": 0.30},      # ≈ 11 m, arbres des deux côtés
	"avenue": {"ecart": 0.40, "chaussee": 0.22},         # ≈ 7 m, arbres
	"rue": {"ecart": 0.22, "chaussee": 0.15},            # ≈ 4 m
	"ruelle": {"ecart": 0.12, "chaussee": 0.09},         # ≈ 2 m, pavée
	"promenade": {"ecart": 0.95, "chaussee": 0.20},      # chaussée côté ville, digue piétonne côté mer
	"rurale": {"ecart": 0.22, "chaussee": 0.15},
}

## Géométrie de la grille. Chaque ligne de grille a sa largeur de voie : les îlots sont donc espacés
## irrégulièrement. Remplie au chargement (_classer_lignes) ; avant, grille régulière.
static var _au := PackedFloat64Array()     # axe de la ligne k, le long de u
static var _av := PackedFloat64Array()
static var lignes_u: Array = []            # type de voie de chaque ligne
static var lignes_v: Array = []
static var _bu := PackedFloat64Array()     # début de l'îlot i, le long de u
static var _bv := PackedFloat64Array()


static func _interp(a: PackedFloat64Array, k: float) -> float:
	if a.is_empty():
		return k * PAS + TROT + RUE / 2.0
	var n := a.size() - 1
	if k <= 0.0:
		return a[0] + k * PAS
	if k >= n:
		return a[n] + (k - n) * PAS
	var i := floori(k)
	return lerpf(a[i], a[i + 1], k - i)


static func axe_u(k: float) -> float:
	return _interp(_au, k)


static func axe_v(k: float) -> float:
	return _interp(_av, k)


static func voie(selon_u: bool, k: int) -> Dictionary:
	## selon_u : voie qui court le long de u, donc posée sur une ligne de v (et inversement).
	var l: Array = lignes_v if selon_u else lignes_u
	var t: String = l[k] if k >= 0 and k < l.size() else "rue"
	var d: Dictionary = VOIES[t].duplicate()
	d["type"] = t
	d["decalage"] = -(d["ecart"] - d["chaussee"]) / 2.0 + 0.03 if t == "promenade" else 0.0
	return d


static func bloc_u(i: int) -> float:
	if i >= 0 and i < _bu.size():
		return _bu[i]
	return axe_u(i) + RUE / 2.0 + TROT


static func bloc_v(j: int) -> float:
	if j >= 0 and j < _bv.size():
		return _bv[j]
	return axe_v(j) + RUE / 2.0 + TROT


static func _axes(types: Array) -> Array:
	var a := PackedFloat64Array()
	var b := PackedFloat64Array()
	var x := 0.0
	for k in types.size():
		var e: float = VOIES[types[k]]["ecart"]
		if k == 0:
			x = e / 2.0 + TROT
		else:
			x += 1.0 + TROT + e / 2.0
		a.append(x)
		b.append(x + e / 2.0 + TROT)
		x += e / 2.0 + TROT
	return [a, b]


## Bord droit (u) d'une parcelle de l cases commençant à i, bord bas (v) de h cases commençant à j.
static func fin_u(i: int, l: int) -> float:
	return bloc_u(i + l - 1) + 1.0


static func fin_v(j: int, h: int) -> float:
	return bloc_v(j + h - 1) + 1.0


static func noeud(p: Vector2i) -> Vector2:
	return Vector2(axe_u(p.x), axe_v(p.y))


static func ecran(u: float, v: float) -> Vector2:
	return Vector2((u - v) * L / 2.0, (u + v) * L * K / 2.0)


## Contrôle du format. Renvoie la liste des problèmes (vide si la carte est utilisable).
static func verifier(d: Variant) -> Array:
	var pb: Array = []
	if not d is Dictionary:
		return ["le fichier n'est pas un objet JSON"]
	for cle in ["graine", "type", "grille", "ilots", "terrains", "voies", "eau", "ponts"]:
		if not d.has(cle):
			pb.append("clé absente : " + cle)
	if not pb.is_empty():
		return pb
	var w := int(d["grille"][0])
	var h := int(d["grille"][1])
	var occupe := {}
	var ids := {}
	for a in d["ilots"] + d["terrains"]:
		for cle in ["id", "i", "j", "l", "h"]:
			if not a.has(cle):
				pb.append("parcelle sans " + cle)
				return pb
		if ids.has(a["id"]):
			pb.append("identifiant en double : " + str(a["id"]))
		ids[a["id"]] = true
		var rurale: bool = a.get("famille", "") == "campagne"
		if rurale:
			# Campagne : parcelles de 1 à 3 cases par côté ; ni quartier ni variante exigés (format 4).
			if not a.get("sous_type", "") in SOUS_TYPES:
				pb.append("%s : sous-type de campagne inconnu" % a["id"])
			if int(a["l"]) < 1 or int(a["l"]) > 3 or int(a["h"]) < 1 or int(a["h"]) > 3:
				pb.append("%s : parcelle de campagne de %d × %d" % [a["id"], int(a["l"]), int(a["h"])])
		else:
			if not a.get("quartier", "") in QUARTIERS:
				pb.append("%s : quartier inconnu %s" % [a["id"], a.get("quartier", "(absent)")])
			if not [int(a["l"]), int(a["h"])] in TAILLES:
				pb.append("%s : taille %d × %d non prévue" % [a["id"], int(a["l"]), int(a["h"])])
		if a.has("famille"):
			if not a["famille"] in FAMILLES:
				pb.append("%s : famille inconnue %s" % [a["id"], a["famille"]])
			if not rurale and not int(a.get("variante", 0)) in [1, 2, 3]:
				pb.append("%s : variante hors 1-3" % a["id"])
		elif not a.get("usage", "") in ["concession"] + USAGES_USINE:
			pb.append("%s : ni famille ni usage connu" % a["id"])
		for x in range(int(a["i"]), int(a["i"]) + int(a["l"])):
			for y in range(int(a["j"]), int(a["j"]) + int(a["h"])):
				var c := Vector2i(x, y)
				if x < 0 or y < 0 or x >= w or y >= h:
					pb.append("%s : hors grille" % a["id"])
				if occupe.has(c):
					pb.append("%s : recouvre %s" % [a["id"], occupe[c]])
				occupe[c] = a["id"]
	for v in d["voies"]:
		if not v.get("classe", "") in ["rue", "route"]:
			pb.append("voie de classe inconnue")
			break
		if absf(v["de"][0] - v["a"][0]) + absf(v["de"][1] - v["a"][1]) != 1.0:
			pb.append("voie non unitaire")
			break
	for e in d["eau"]:
		if not e.get("type", "") in ["mer", "riviere"] or e.get("trace", []).size() < 2:
			pb.append("eau : type ou tracé invalide")
	var usages := {}
	for t in d["terrains"]:
		usages[t["usage"]] = usages.get(t["usage"], 0) + 1
	for u in ["usine_joueur", "usine_rival"]:
		if usages.get(u, 0) != 1:
			pb.append("il faut exactement un terrain " + u)
	if usages.get("usine_rival_2", 0) > 1:
		pb.append("au plus un terrain usine_rival_2")
	return pb


## `usages` (0.18a1) : à qui va chaque terrain d'usine de la carte, d'une partie à l'autre (usage de la carte -> usage).
func charger(chemin: String, usages := {}) -> Array:
	var texte := FileAccess.get_file_as_string(chemin)
	var d: Variant = JSON.parse_string(texte)
	var pb := verifier(d)
	if not pb.is_empty():
		return pb
	for t in d["terrains"]:
		t["usage"] = usages.get(t["usage"], t["usage"])
	carte = d
	gw = int(d["grille"][0])
	gh = int(d["grille"][1])
	_rng.seed = int(d["graine"]) * 7919 + 13
	parcelles.clear()
	campagne.clear()
	voies.clear()
	urbain.clear()
	manques.clear()
	# Les nombres JSON arrivent tous en flottants : on les remet en entiers une fois pour toutes.
	for a in d["ilots"] + d["terrains"]:
		for cle in ["i", "j", "l", "h"]:
			a[cle] = int(a[cle])
		if a.has("variante"):
			a["variante"] = int(a["variante"])
		if a.get("famille", "") == "campagne":
			# variante visuelle : celle du fichier (format 3) ou tirée de la position (format 4)
			a["vis"] = int(a["variante"]) if a.has("variante") else 1 + absi((a["i"] * 73856093) ^ (a["j"] * 19349663)) % 3
			campagne.append(a)
		else:
			parcelles.append(a)
			for x in range(a["i"], a["i"] + a["l"]):
				for y in range(a["j"], a["j"] + a["h"]):
					urbain[Vector2i(x, y)] = a
	for v in d["voies"]:
		voies.append({"a": Vector2i(int(v["de"][0]), int(v["de"][1])), "b": Vector2i(int(v["a"][0]), int(v["a"][1])),
				"route": v["classe"] == "route"})
	_classer_lignes()
	_routes_rurales()
	_tracer_rail()
	_chemins_de_ferme()
	_choisir_circuit()
	_choisir_terrains_usine()
	_choisir_champ_de_foire()
	_choisir_rues_de_fete()
	_construire()
	return []


## Rectangle d'emprise de la carte dans le monde (pour cadrer la vue).
func emprise() -> Rect2:
	var m := 0.6
	var r := Rect2(ecran(-m, -m), Vector2.ZERO)
	for p in [ecran(axe_u(gw) + m, -m), ecran(-m, axe_v(gh) + m), ecran(axe_u(gw) + m, axe_v(gh) + m)]:
		r = r.expand(p)
	return r


func emprise_ville() -> Rect2:
	var r := Rect2()
	var premier := true
	for c in urbain:
		for p in [ecran(bloc_u(c.x), bloc_v(c.y)), ecran(bloc_u(c.x) + 1.0, bloc_v(c.y)), ecran(bloc_u(c.x), bloc_v(c.y) + 1.0),
				ecran(bloc_u(c.x) + 1.0, bloc_v(c.y) + 1.0)]:
			if premier:
				r = Rect2(p, Vector2.ZERO)
				premier = false
			else:
				r = r.expand(p)
	return r.grow(L * 0.6)


## Centre à l'écran d'un quartier (barycentre de ses cases).
func centre_quartier(q: String) -> Vector2:
	if carte.has("reserve"):             # 0.18a2 : un quartier à cheval sur la rivière est nommé dans son plus grand morceau
		if not _centres.has(q):
			_centres[q] = _centre_du_plus_grand(q)
		return _centres[q]
	var s := Vector2.ZERO
	var n := 0
	for c in urbain:
		if urbain[c]["quartier"] == q:
			s += Vector2(bloc_u(c.x) + 0.5, bloc_v(c.y) + 0.5)
			n += 1
	if n == 0:
		return Vector2.ZERO
	return ecran(s.x / n, s.y / n)


func _centre_du_plus_grand(q: String) -> Vector2:
	var reste := {}
	for c in urbain:
		if urbain[c]["quartier"] == q:
			reste[c] = true
	var best: Array = []
	for c in reste.keys():
		if not reste.has(c):
			continue
		var bloc := [c]
		reste.erase(c)
		var k := 0
		while k < bloc.size():
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				if reste.has(bloc[k] + d):
					reste.erase(bloc[k] + d)
					bloc.append(bloc[k] + d)
			k += 1
		if bloc.size() > best.size():
			best = bloc
	if best.is_empty():
		return Vector2.ZERO
	var s := Vector2.ZERO
	for c in best:
		s += Vector2(bloc_u(c.x) + 0.5, bloc_v(c.y) + 0.5)
	s /= best.size()
	var pres := Vector2.ZERO                       # un quartier en équerre a son milieu ailleurs : son îlot le plus proche
	for c in best:
		var m := Vector2(bloc_u(c.x) + 0.5, bloc_v(c.y) + 0.5)
		if pres == Vector2.ZERO or m.distance_to(s) < pres.distance_to(s):
			pres = m
	return ecran(s.x, s.y) if pres.distance_to(s) < 1.1 else ecran(pres.x, pres.y)


func centre_parcelle(a: Dictionary) -> Vector2:
	return ecran((bloc_u(a["i"]) + fin_u(a["i"], a["l"])) / 2.0, (bloc_v(a["j"]) + fin_v(a["j"], a["h"])) / 2.0)


func _noter(manque: String) -> void:
	manques[manque] = manques.get(manque, 0) + 1


func _construire() -> void:
	_uniques.clear()
	potagers.clear()
	amenagements.clear()
	stationnements.clear()
	digues.clear()
	obstacles.clear()
	rases.clear()
	_dalles = null
	for n in get_children():
		remove_child(n)
		n.queue_free()
	var sh := Shader.new()
	sh.code = SHADER_RIVAL
	_mat_rival = ShaderMaterial.new()
	_mat_rival.shader = sh
	_mat_adler = ShaderMaterial.new()
	_mat_adler.shader = sh
	_mat_adler.set_shader_parameter("prune", true)
	sol = preload("res://ville/sol.gd").new()
	sol.ville = self
	sol.transform = Transform2D(Vector2(L / 2.0, L * K / 2.0), Vector2(-L / 2.0, L * K / 2.0), Vector2.ZERO)
	add_child(sol)
	sol_cuit = Sprite2D.new()
	sol_cuit.centered = false
	sol_cuit.visible = false
	sol_cuit.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(sol_cuit)
	_cuire_sol()
	# 0.14a2 : les ombres portées, une seule image sous les ombres de contact
	ombre_portee = Sprite2D.new()
	ombre_portee.centered = false
	ombre_portee.visible = false
	ombre_portee.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var sh_p := Shader.new()               # le code d'abord, la matière ensuite : posé sur un dessin avant d'avoir
	sh_p.code = SHADER_PORTEES             # son code, un shader n'est jamais appliqué (Godot 4.4, rendu Compatibility)
	var mat_p := ShaderMaterial.new()
	mat_p.shader = sh_p
	ombre_portee.material = mat_p
	add_child(ombre_portee)
	_regler_matiere_portees()
	ombres = Node2D.new()
	add_child(ombres)
	_ombres_attente.clear()
	_portees_attente.clear()
	_groupes_portees.clear()
	_portees_signe = 0
	objets = Node2D.new()
	objets.child_entered_tree.connect(_noter_objet, CONNECT_DEFERRED)
	objets.y_sort_enabled = true
	add_child(objets)
	echelles = preload("res://ville/echelles.gd").new(objets)
	for a in campagne:
		_poser_campagne(a)
	_reperes_campagne()
	var occupes := _concessions_occupees() if demo else {}
	usines.clear()
	_par_id.clear()
	_choisir_decors()
	_choisir_lieux()
	_poser_circuit()
	for a in parcelles:
		_par_id[a["id"]] = a
		_courante = a["id"]
		var usage: String = a.get("usage", "")
		if usage in USAGES_USINE:
			poser_ombres()                # 0.14a2 : l'usine a son groupe d'ombres ; agrandie, on ne recuit que le sien
			_poser_usine(a)
			poser_ombres()
		elif usage == "concession":
			if occupes.has(a["id"]):
				_poser_concession(a, occupes[a["id"]])
		else:
			_poser_ilot(a)
	for cle in terrains_usine:             # 0.15a5 : les usines qu'on pourra bâtir ailleurs, cachées
		var t: Dictionary = terrains_usine[cle]
		_par_id[t["id"]] = t
		_courante = t["id"]
		poser_ombres()
		_poser_usine(t)
		poser_ombres()
		montrer_terrain(cle, 0)
	_courante = ""
	_alignements()
	_arbres_de_quai()
	_front_de_mer()
	if demo:
		_poser_voitures()
	poser_ombres()


## Fait un maillage des ombres en attente et le pose sous les dessins. Renvoie son nœud (null s'il n'y avait rien).
func poser_ombres() -> MeshInstance2D:
	if (_ombres_attente.is_empty() and _portees_attente.is_empty()) or ombres == null:
		return null
	var mi := _maille_contact(_ombres_attente)
	_ombres_attente.clear()
	if not _portees_attente.is_empty():          # les ombres portées du même îlot : cuites tant qu'il est montré
		_groupes_portees.append({"noeud": mi, "ombres": _portees_attente.duplicate(), "vus": "?"})
		_portees_attente.clear()
		mi.visibility_changed.connect(demander_ombres)
		mi.tree_exiting.connect(demander_ombres)       # partie reprise plus tôt : l'îlot s'en va, son ombre aussi
		demander_ombres()
	return mi


## 0.15a5 : l'ombre de contact des derniers dessins posés (depuis n0) suit le dessin sp : caché, il n'en a pas. Les
## modules d'usine qu'on n'a pas encore bâtis laissaient leur ombre dans la cour.
func _ombre_liee(sp: Sprite2D, n0: int) -> void:
	if _ombres_attente.size() <= n0 or ombres == null:
		return
	var mi := _maille_contact(_ombres_attente.slice(n0))
	_ombres_attente.resize(n0)
	sp.visibility_changed.connect(func():
		if is_instance_valid(mi):
			mi.visible = sp.visible)


func _maille_contact(liste: Array) -> MeshInstance2D:
	var sommets := PackedVector2Array()
	var couleurs := PackedColorArray()
	var indices := PackedInt32Array()
	for o in liste:
		var pts: PackedVector2Array = o[0]
		var n := pts.size()
		var centre := Vector2.ZERO
		for q in pts:
			centre += q
		centre /= float(n)
		var base := sommets.size()
		var plein := Color(0.07, 0.06, 0.05, float(o[2]))
		var nul := Color(0.07, 0.06, 0.05, 0.0)
		sommets.append(centre)
		couleurs.append(plein)
		for q in pts:                      # le pied, plein
			sommets.append(q)
			couleurs.append(plein)
		for q in pts:                      # le bord, où l'ombre s'éteint
			sommets.append(q + (q - centre).normalized() * float(o[1]))
			couleurs.append(nul)
		for k in n:
			var k2 := (k + 1) % n
			indices.append_array([base, base + 1 + k, base + 1 + k2])
			indices.append_array([base + 1 + k, base + 1 + n + k, base + 1 + n + k2])
			indices.append_array([base + 1 + k, base + 1 + n + k2, base + 1 + k2])
	var tab := []
	tab.resize(Mesh.ARRAY_MAX)
	tab[Mesh.ARRAY_VERTEX] = sommets
	tab[Mesh.ARRAY_COLOR] = couleurs
	tab[Mesh.ARRAY_INDEX] = indices
	var mi := MeshInstance2D.new()
	if not sommets.is_empty():
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, tab)
		mi.mesh = m
	ombres.add_child(mi)
	return mi


# ----------------------------------------------------------------------------- ombres portées (0.14a2)
const SHADER_PORTEES := """
shader_type canvas_item;
uniform vec3 teinte = vec3(0.07, 0.08, 0.14);
uniform float force = 0.3;
void fragment() {
	COLOR = vec4(teinte, texture(TEXTURE, UV).r * force);
}
"""


func _regler_matiere_portees() -> void:
	if ombre_portee == null:
		return
	ombre_portee.material.set_shader_parameter("teinte", Vector3(teinte_portees.r, teinte_portees.g, teinte_portees.b))
	ombre_portee.material.set_shader_parameter("force", force_portees)


## Le réglage des options : montre ou cache les ombres portées (celles de contact restent).
func montrer_ombres_portees(oui: bool) -> void:
	ombres_portees = oui
	if ombre_portee != null:
		ombre_portee.visible = oui and ombre_portee.texture != null


## Le soleil de la saison : la longueur de l'ombre par pixel de hauteur (LONGUEUR_MAXI au plus), son opacité, sa
## teinte. Recuit si la longueur change ; l'opacité et la teinte ne coûtent rien.
func regler_soleil(longueur: float, force: float, teinte := Color(0.07, 0.08, 0.14)) -> void:
	force_portees = force
	teinte_portees = teinte
	_regler_matiere_portees()
	var s := Vector2(0.976, 0.22) * minf(longueur, LONGUEUR_MAXI)
	if not s.is_equal_approx(soleil):
		soleil = s
		demander_ombres()


## Demande une cuisson des ombres portées ; plusieurs demandes dans la même image n'en font qu'une.
func demander_ombres() -> void:
	if _portees_demandees or not is_inside_tree() or is_queued_for_deletion():
		return
	_portees_demandees = true
	_cuire_portees.call_deferred()


## Le bord arrière de l'emprise d'un bâtiment, en hauteur au-dessus de son coin avant, à l'abscisse dx (à l'écran).
static func _arriere(dx: float, g: float, d: float) -> float:
	return (g + (dx + g)) * K if dx <= d - g else (d + (d - dx)) * K


## Découpe un bâtiment en bandes verticales de hauteur à peu près égale, d'après le profil de son toit : [dx de
## gauche, dx de droite, hauteur], à l'écran, depuis son coin avant. La hauteur d'une bande est la distance entre la
## ligne du toit et le bord arrière de l'emprise. L'ombre garde ainsi la forme du toit : un pignon, un clocher, une
## cheminée d'usine. Six bandes au plus.
func _bandes_batiment(chemin: String, ancre: Vector2, faces: Vector2, miroir: bool, echelle: float) -> Array:
	if _toits.is_empty():
		_toits = {"": []}
		if FileAccess.file_exists("res://assets/batiments/toits.json"):
			var dd = JSON.parse_string(FileAccess.get_file_as_string("res://assets/batiments/toits.json"))
			if dd is Dictionary:
				_toits = dd
	var g := faces.x
	var d := faces.y
	var secours := [[-g * echelle, d * echelle, maxf(0.0, ancre.y - (g + d) * K * 0.8) * echelle]]
	var t: Array = _toits.get(chemin.get_file().get_basename(), [])
	if t.size() < 3:
		return secours
	var prof: Array = t[2]
	var n := prof.size()
	var points := []                       # [dx, hauteur], de gauche à droite
	for k in n:
		if prof[k] < 0:
			continue
		var dx := (float(k) + 0.5) * float(t[0]) / float(n) - ancre.x
		if miroir:
			dx = -dx                        # l'image est retournée autour de son ancre
		if dx < -g or dx > d:
			continue
		points.append([dx, maxf(0.0, ancre.y - float(prof[k]) - _arriere(dx, g, d))])
	if points.is_empty():
		return secours
	points.sort_custom(func(a, b): return a[0] < b[0])
	# une bande par colonne, puis on réunit les deux voisines les plus proches en hauteur jusqu'à n'en garder que six
	# au plus, et tant que deux voisines se valent (à 12 % ou 8 pixels près) : un clocher, une cheminée gardent leur pointe
	var bandes := []                       # [première colonne, après la dernière, hauteur moyenne]
	for k in points.size():
		bandes.append([k, k + 1, float(points[k][1])])
	while bandes.size() > 1:
		var meilleur := -1
		var ecart := INF
		for k in bandes.size() - 1:
			var e: float = absf(bandes[k][2] - bandes[k + 1][2])
			if e < ecart:
				ecart = e
				meilleur = k
		var a: Array = bandes[meilleur]
		var b: Array = bandes[meilleur + 1]
		if bandes.size() <= 6 and ecart > maxf(8.0, 0.12 * maxf(a[2], b[2])):
			break
		var na: int = a[1] - a[0]
		var nb: int = b[1] - b[0]
		bandes[meilleur] = [a[0], b[1], (a[2] * na + b[2] * nb) / float(na + nb)]
		bandes.remove_at(meilleur + 1)
	var out := []
	for b in bandes:
		var x0: float = -g if b[0] == 0 else (points[b[0] - 1][0] + points[b[0]][0]) / 2.0
		var x1: float = d if b[1] == points.size() else (points[b[1] - 1][0] + points[b[1]][0]) / 2.0
		out.append([x0 * echelle, x1 * echelle, float(b[2]) * echelle])
	return out


## Le morceau de l'emprise (losange de coin avant « coin », de faces g et d) entre deux abscisses, dans le plan.
static func _bande_au_plan(coin: Vector2, g: float, d: float, x0: float, x1: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	pts.append(plan(coin + Vector2(x0, -absf(x0) * K)))
	if x0 < 0.0 and x1 > 0.0:
		pts.append(plan(coin))
	pts.append(plan(coin + Vector2(x1, -absf(x1) * K)))
	pts.append(plan(coin + Vector2(x1, -_arriere(x1, g, d))))
	if x0 < d - g and x1 > d - g:
		pts.append(plan(coin + Vector2(d - g, -(g + d) * K)))
	pts.append(plan(coin + Vector2(x0, -_arriere(x0, g, d))))
	return pts


## Ajoute aux tableaux l'ombre d'un polygone convexe du plan haut de h pixels : le polygone déplacé, et le balayage
## de chacun de ses côtés. Le déplacement est fait par la carte graphique (SHADER_CUISSON) : chaque sommet porte sa
## hauteur, et changer de saison ne refait aucun maillage.
static func _ajouter_ombre(sommets: PackedVector2Array, hauteurs: PackedVector2Array, pts: PackedVector2Array, h: float) -> void:
	var n := pts.size()
	var haut := Vector2(h, 0.0)
	for k in range(1, n - 1):
		sommets.append(pts[0])
		sommets.append(pts[k])
		sommets.append(pts[k + 1])
		hauteurs.append(haut)
		hauteurs.append(haut)
		hauteurs.append(haut)
	for k in n:
		var a := pts[k]
		var b := pts[(k + 1) % n]
		sommets.append(a)
		sommets.append(b)
		sommets.append(b)
		sommets.append(a)
		sommets.append(b)
		sommets.append(a)
		hauteurs.append(Vector2.ZERO)
		hauteurs.append(Vector2.ZERO)
		hauteurs.append(haut)
		hauteurs.append(Vector2.ZERO)
		hauteurs.append(haut)
		hauteurs.append(haut)


static func _maille_ombres(sommets: PackedVector2Array, hauteurs: PackedVector2Array, valeur: float) -> ArrayMesh:
	if sommets.is_empty():
		return null
	var couleurs := PackedColorArray()
	couleurs.resize(sommets.size())
	couleurs.fill(Color(valeur, valeur, valeur, 1.0))
	var tab := []
	tab.resize(Mesh.ARRAY_MAX)
	tab[Mesh.ARRAY_VERTEX] = sommets
	tab[Mesh.ARRAY_TEX_UV] = hauteurs
	tab[Mesh.ARRAY_COLOR] = couleurs
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, tab)
	return m


## Un dessin encore dans la ville (ni libéré, ni en train de partir).
static func _en_place(n) -> bool:
	return is_instance_valid(n) and n.is_inside_tree() and not n.is_queued_for_deletion()


## Les deux maillages d'un groupe d'ombres (arbres, bâtiments), refaits seulement si un de ses dessins est apparu ou
## a disparu : un dessin caché (atelier pas encore bâti, usine montrée en transparence) ne jette pas d'ombre.
func _mailler_groupe(g: Dictionary) -> void:
	var vus := ""
	for o in g["ombres"]:
		if o[0] == "pied":
			var sp = o[5] if o.size() > 5 else null
			vus += "1" if sp == null or (_en_place(sp) and sp.visible and sp.modulate.a >= 0.5) else "0"
	if vus == g["vus"]:
		return
	g["vus"] = vus
	var sa := PackedVector2Array()
	var ha := PackedVector2Array()
	var sb := PackedVector2Array()
	var hb := PackedVector2Array()
	var boite := Rect2()
	var premier := true
	var plus_long := Vector2(0.976, 0.22) * LONGUEUR_MAXI
	var k_b := 0
	var compte := 0
	for o in g["ombres"]:
		var pied: Vector2 = o[1]
		var haut := 0.0
		var large := 0.0
		if o[0] == "rond":
			var r: float = o[2]
			haut = 2.2 * r
			large = r
			var pts := PackedVector2Array()
			for k in 10:
				var a := TAU * float(k) / 10.0
				pts.append(plan(pied + Vector2(cos(a), sin(a) * K) * r * 0.95))
			# la couronne : le même ovale, tout entier déplacé (les balayages de _ajouter_ombre ne servent pas ici)
			for k in range(1, 9):
				sa.append(pts[0])
				sa.append(pts[k])
				sa.append(pts[k + 1])
				for q in 3:
					ha.append(Vector2(haut, 0.0))
			var t := Vector2(-0.22, 0.976) * maxf(1.5, r * 0.07)             # le tronc : un trait du pied à la couronne
			var q0 := plan(pied - t)
			var q1 := plan(pied + t)
			sa.append_array(PackedVector2Array([q0, q1, q1, q0, q1, q0]))
			ha.append_array(PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2(haut, 0), Vector2.ZERO, Vector2(haut, 0), Vector2(haut, 0)]))
			compte += 1
		else:
			var montre := vus[k_b] == "1"
			k_b += 1
			if not montre:
				continue
			large = float(o[2]) + float(o[3])
			for b in o[4]:
				if b[2] < 2.0:
					continue
				haut = maxf(haut, b[2])
				_ajouter_ombre(sb, hb, _bande_au_plan(pied, o[2], o[3], b[0], b[1]), b[2])
			compte += 1
		for q in [pied + Vector2(-large, large), pied + Vector2(large, -large * 1.3) + plus_long * haut, pied + Vector2(-large, -large * 1.3), pied + Vector2(large, large) + plus_long * haut]:
			var qp := plan(q)
			boite = Rect2(qp, Vector2.ZERO) if premier else boite.expand(qp)
			premier = false
	g["arbres"] = _maille_ombres(sa, ha, 0.8)
	g["batis"] = _maille_ombres(sb, hb, 1.0)
	g["boite"] = boite
	g["compte"] = compte


const LONGUEUR_MAXI := 1.6              # la plus longue ombre de l'année (hiver), pour l'étendue de la texture
const SHADER_CUISSON := """
shader_type canvas_item;
uniform vec2 soleil = vec2(0.0);
void vertex() {
	VERTEX += soleil * UV.x;
}
"""


## Cuit toutes les ombres portées de la ville dans une texture, dans le repère du plan. Les arbres d'abord, les
## bâtiments par-dessus : rien ne s'additionne. Un îlot en chantier ne jette pas d'ombre.
func _cuire_portees() -> void:
	_portees_demandees = false
	if _portees_en_cours:
		_portees_demandees = true          # recommencer à la fin de la cuisson en cours
		return
	_portees_en_cours = true
	var attente := intervalle_ombres - float(Time.get_ticks_msec() - _derniere_cuisson) / 1000.0
	if attente > 0.0:
		await get_tree().create_timer(attente).timeout
		_portees_demandees = false         # les demandes arrivées pendant l'attente sont servies par cette cuisson
	_derniere_cuisson = Time.get_ticks_msec()
	var t0 := Time.get_ticks_msec()
	var boite := Rect2()
	var premier := true
	var compte := 0
	var vivants := []
	var montres := []
	for g in _groupes_portees:
		if g["noeud"] != null and not _en_place(g["noeud"]):
			continue
		if g["noeud"] == null and g["ombres"].all(func(o): return o.size() > 5 and not _en_place(o[5])):
			continue                           # une concession fermée
		vivants.append(g)
		if g["noeud"] != null and not g["noeud"].visible:
			continue
		_mailler_groupe(g)
		if g["compte"] == 0:
			continue
		montres.append(g)
		compte += g["compte"]
		boite = g["boite"] if premier else boite.merge(g["boite"])
		premier = false
	_groupes_portees = vivants
	# rien de changé depuis la dernière cuisson (un îlot posé caché, en attente de son chantier) : rien à refaire
	var signe := [soleil]
	for g in montres:
		signe.append(g["noeud"].get_instance_id() if g["noeud"] != null else 0)
		signe.append(g["vus"])
	if signe.hash() == _portees_signe and compte == portees_comptees and ombre_portee.texture != null:
		_portees_en_cours = false
		if _portees_demandees:
			_portees_demandees = false
			demander_ombres()
		return
	_portees_signe = signe.hash()
	portees_comptees = compte
	portees_ms[0] = Time.get_ticks_msec() - t0
	portees_maillage_max = maxi(portees_maillage_max, portees_ms[0])
	if compte == 0 or boite.size.x <= 0.0 or boite.size.y <= 0.0:
		ombre_portee.texture = null
		ombre_portee.visible = false
		_portees_octets = PackedByteArray()
		_fin_cuisson()
		return
	# l'étendue est celle de toute la ville, îlots à venir compris : la texture ne change pas de taille en cours de partie
	boite = boite.merge(Rect2(-0.6, -0.6, axe_u(gw) + 1.2, axe_v(gh) + 1.2))
	var r_px: float = floorf(minf(128.0, 3072.0 / maxf(boite.size.x, boite.size.y)))
	if _mat_cuisson == null:
		var sh := Shader.new()
		sh.code = SHADER_CUISSON
		_mat_cuisson = ShaderMaterial.new()
		_mat_cuisson.shader = sh
	_mat_cuisson.set_shader_parameter("soleil", Vector2(soleil.x / L + soleil.y / (L * K), soleil.y / (L * K) - soleil.x / L))
	var vp := SubViewport.new()
	vp.size = Vector2i(ceili(boite.size.x * r_px), ceili(boite.size.y * r_px))
	vp.disable_3d = true
	vp.transparent_bg = false
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	var fond := ColorRect.new()
	fond.color = Color.BLACK
	fond.size = Vector2(vp.size)
	vp.add_child(fond)
	for cle in ["arbres", "batis"]:
		for g in montres:
			if g[cle] == null:
				continue
			var mi := MeshInstance2D.new()
			mi.mesh = g[cle]
			mi.material = _mat_cuisson
			mi.transform = Transform2D(Vector2(r_px, 0), Vector2(0, r_px), -boite.position * r_px)
			vp.add_child(mi)
	add_child(vp)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	if not is_instance_valid(vp):
		_portees_en_cours = false
		return
	var t1 := Time.get_ticks_msec()
	var img: Image = vp.get_texture().get_image()
	vp.queue_free()
	if img == null or img.is_empty():
		_fin_cuisson()
		return
	img.convert(Image.FORMAT_R8)
	var petit: Image = img.duplicate()
	petit.resize(maxi(1, img.get_width() / 2), maxi(1, img.get_height() / 2), Image.INTERPOLATE_BILINEAR)
	_portees_octets = petit.get_data()
	_portees_carte = Vector2i(petit.get_width(), petit.get_height())
	_portees_res = r_px / 2.0
	_portees_origine = boite.position
	img.generate_mipmaps()
	ombre_portee.texture = ImageTexture.create_from_image(img)
	ombre_portee.transform = Transform2D(Vector2(L / 2.0, L * K / 2.0) / r_px, Vector2(-L / 2.0, L * K / 2.0) / r_px,
			ecran(boite.position.x, boite.position.y))
	ombre_portee.visible = ombres_portees
	ombre_portee.set_meta("resolution", r_px)
	portees_ms[1] = Time.get_ticks_msec() - t1
	_fin_cuisson()


func _fin_cuisson() -> void:
	_portees_en_cours = false
	portees_cuites += 1
	ombres_cuites.emit()
	if _portees_demandees:
		_portees_demandees = false
		demander_ombres()


## À quel point un point du plan est à l'ombre d'un bâtiment ou d'un arbre : de 0 (au soleil) à 1. Lu par les
## voitures et les passants, qui s'assombrissent en passant à l'ombre. 0 quand les ombres sont coupées.
func ombre_au_plan(q: Vector2) -> float:
	if not ombres_portees or _portees_octets.is_empty():
		return 0.0
	var x := int((q.x - _portees_origine.x) * _portees_res)
	var y := int((q.y - _portees_origine.y) * _portees_res)
	if x < 0 or y < 0 or x >= _portees_carte.x or y >= _portees_carte.y:
		return 0.0
	return float(_portees_octets[y * _portees_carte.x + x]) / 255.0


## Note l'ombre de contact d'un bâtiment : le losange de son pied (coin avant, largeurs des deux faces à l'écran),
## un peu décalé vers la droite — la lumière des dessins vient du haut à gauche. Et son ombre portée (0.14a2) : le
## même losange, découpé en bandes de hauteurs connues (_bandes_batiment).
func _ombre_pied(coin: Vector2, gauche: float, droite: float, bandes: Array = []) -> void:
	if gauche <= 2.0 or droite <= 2.0:
		return
	var dec := Vector2(clampf(0.05 * (gauche + droite), 2.0, 9.0), 1.0)
	var f := coin + dec
	var pts := PackedVector2Array([f, f + Vector2(droite, -droite * K), f + Vector2(droite - gauche, -(droite + gauche) * K), f + Vector2(-gauche, -gauche * K)])
	_ombres_attente.append([pts, clampf(0.11 * (gauche + droite), 6.0, 20.0), 0.40])
	if bandes.is_empty():
		bandes = [[-gauche, droite, 0.6 * (gauche + droite)]]
	_portees_attente.append(["pied", coin, gauche, droite, bandes])


## Note l'ombre d'un arbre ou d'un objet rond : une ellipse aplatie sous son pied, et l'ombre portée de sa couronne.
func _ombre_ronde(pied: Vector2, rayon: float) -> void:
	var pts := PackedVector2Array()
	for k in 10:
		var a := TAU * float(k) / 10.0
		pts.append(pied + Vector2(rayon * 0.28, 0.0) + Vector2(cos(a), sin(a) * K) * rayon * 0.45)
	_ombres_attente.append([pts, rayon * 0.6, 0.30])
	_portees_attente.append(["rond", pied, rayon])


func parcelle(id: String) -> Dictionary:
	return _par_id.get(id, {})


# ----------------------------------------------------------------------------- îlots rasés (0.18a1)
## Un îlot racheté pour y bâtir une concession : ses maisons et ses arbres disparaissent (cachés, pas détruits : d'autres
## scripts les connaissent), son sol devient celui d'un terrain de concession.
var rases := {}                    # id -> [dessins cachés]
var _dalles: Node2D


class _Dalles extends Node2D:
	const Sol = preload("res://ville/sol.gd")
	var ville

	func _draw() -> void:
		for id in ville.rases:
			var r: Rect2 = ville.sol._terrain(ville.parcelle(id))
			var cote: float = Sol.MAILLE_RUE[Sol.PAVES]
			var pts := PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
			var base := (pts[0] / cote / 64.0).floor() * 64.0
			var uv := PackedVector2Array()
			for p in pts:
				uv.append(p / cote - base + Vector2(0.0, 300.0 * Sol.PAVES))
			draw_polygon(pts, PackedColorArray([Sol.PAVE, Sol.PAVE, Sol.PAVE, Sol.PAVE]), uv)


func raser(id: String) -> bool:
	var a := parcelle(id)
	if rases.has(id) or a.is_empty() or a.has("usage"):
		return false
	var caches := []
	for n in objets.get_children():
		if n is CanvasItem and String(n.get_meta("parcelle", "")) == id and n.visible:
			n.visible = false
			caches.append(n)
	rases[id] = caches
	if _dalles == null:
		_dalles = _Dalles.new()
		_dalles.ville = self
		_dalles.transform = sol.transform
		_dalles.material = sol.material
		add_child(_dalles)
		move_child(_dalles, ombres.get_index() + 1)       # sur les ombres de contact des maisons parties
	_dalles.queue_redraw()
	demander_ombres()
	return true


## Une autre partie (ou une dépense annulée) : les maisons sont toujours là.
func relever(id: String) -> void:
	for n in rases.get(id, []):
		if is_instance_valid(n):
			n.visible = true
	rases.erase(id)
	if _dalles != null:
		_dalles.queue_redraw()
	demander_ombres()


## Repère du plan (unités d'îlot) depuis un point du monde, et inversement via ecran().
static func plan(p: Vector2) -> Vector2:
	return Vector2(p.x / L + p.y / (L * K), p.y / (L * K) - p.x / L)


## Parcelle de ville (îlot ou terrain) sous un point du monde, au niveau du sol ; {} sinon.
func parcelle_au_sol(p: Vector2) -> Dictionary:
	var q := plan(p)
	var c := Vector2i(_au.bsearch(q.x) - 1, _av.bsearch(q.y) - 1)
	if _au.is_empty():
		c = Vector2i(floori((q.x - TROT - RUE / 2.0) / PAS), floori((q.y - TROT - RUE / 2.0) / PAS))
	for cle in terrains_usine:
		var t: Dictionary = terrains_usine[cle]
		if c.x >= t["i"] and c.x < t["i"] + t["l"] and c.y >= t["j"] and c.y < t["j"] + t["h"]:
			return t
	return urbain.get(c, {})


## Le moteur de rendu « Compatibility » ne lisse pas les bords des formes dessinées. Dans le repère du
## plan, tous les bords sont droits : on y rend le sol une fois dans une texture, que le filtrage lisse
## ensuite à l'écran. De près, la texture deviendrait floue : on repasse alors au dessin vectoriel.
func _cuire_sol() -> void:
	var marge := 0.6
	var origine := Vector2(-marge, -marge)
	var etendue := Vector2(axe_u(gw) + 2.0 * marge, axe_v(gh) + 2.0 * marge)
	var r: float = floorf(minf(160.0, 4096.0 / maxf(etendue.x, etendue.y)))
	var vp := SubViewport.new()
	vp.size = Vector2i(ceili(etendue.x * r), ceili(etendue.y * r))
	vp.disable_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	var copie: Node2D = preload("res://ville/sol.gd").new()
	copie.ville = self
	copie.source = sol                     # même maillage, enregistré au premier dessin (la ville est alors complète)
	copie.transform = Transform2D(Vector2(r, 0), Vector2(0, r), -origine * r)
	vp.add_child(copie)
	add_child(vp)
	# le même plan en demi-taille, avec le genre de culture seulement : la saison se pose dessus sans rien recuire
	var vm := SubViewport.new()
	vm.size = vp.size / 2
	vm.disable_3d = true
	vm.render_target_update_mode = SubViewport.UPDATE_ONCE
	var plan_champs: Node2D = preload("res://ville/sol.gd").new()
	plan_champs.ville = self
	plan_champs.source = sol
	plan_champs.transform = Transform2D(Vector2(r / 2.0, 0), Vector2(0, r / 2.0), -origine * r / 2.0)
	vm.add_child(plan_champs)
	add_child(vm)
	plan_champs.material.set_shader_parameter("masque", true)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	img.generate_mipmaps()
	sol_cuit.texture = ImageTexture.create_from_image(img)
	sol_cuit.transform = Transform2D(Vector2(L / 2.0, L * K / 2.0) / r, Vector2(-L / 2.0, L * K / 2.0) / r,
			ecran(origine.x, origine.y))
	sol_cuit.set_meta("resolution", r)
	var im := vm.get_texture().get_image()
	im.convert(Image.FORMAT_RG8)          # rouge : les cultures ; vert : les rues pavées (0.15a7)
	im.generate_mipmaps()
	masque_champs = ImageTexture.create_from_image(im)
	vp.queue_free()
	vm.queue_free()
	sol_pret.emit()


## 0.15a7 : le milieu de la ville, dans le plan (les rues s'y goudronnent d'abord).
func coeur_du_plan() -> Vector2:
	var c := _centre_plan("centre")
	return c if c != Vector2.ZERO else Vector2(axe_u(gw), axe_v(gh)) / 2.0


## À appeler quand le zoom change : sol cuit de loin, sol vectoriel de près.
func regler_detail(zoom: float) -> void:
	if echelles != null and is_inside_tree():
		echelles.regler(zoom * (echelle_ecran if echelle_ecran > 0.0 else get_viewport().get_final_transform().get_scale().x))
	if sol_cuit == null or sol_cuit.texture == null:
		return
	var r: float = sol_cuit.get_meta("resolution", 128.0)
	var de_pres: bool = zoom * L * 0.59 > r * 1.25      # la texture serait agrandie de plus d'un quart
	sol.visible = de_pres
	sol_cuit.visible = not de_pres


## « faces » (0.10a18) : largeurs à l'écran, en pixels de l'image, des faces gauche (selon u) et droite (selon v) d'un
## bâtiment ; (-1, -1) : prises de part et d'autre de l'ancre. Le bâtiment est alors rangé en profondeur par le centre
## de son emprise au sol, et non plus par son coin avant : un passant qui longe sa façade de devant passait derrière
## lui (il semblait marcher dans le mur) dès qu'il était plus près du coin gauche ou droit que du coin avant.
func _image(chemin: String, pos_profondeur: Vector2, pos_dessin: Vector2, ancre: Vector2, echelle := 1.0,
		miroir := false, faces := Vector2.ZERO, ombre := true) -> Sprite2D:
	var sp := Sprite2D.new()
	sp.texture = load(chemin)
	if faces != Vector2.ZERO:
		if faces.x < 0.0:
			faces = Vector2(ancre.x, sp.texture.get_width() - ancre.x)
		if miroir:
			faces = Vector2(faces.y, faces.x)
		var w: float = faces.x * echelle * 2.0 / L        # emprise selon u, puis selon v
		var h: float = faces.y * echelle * 2.0 / L
		pos_profondeur += Vector2((h - w) * L / 2.0, -(w + h) * L * K / 2.0) / 2.0
		if ombre:
			_ombre_pied(pos_dessin, faces.x * echelle, faces.y * echelle, _bandes_batiment(chemin, ancre, faces, miroir, echelle))
			_portees_attente[-1].append(sp)       # le dessin qui la jette : caché, il n'a pas d'ombre
	sp.centered = false
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	sp.scale = Vector2.ONE * echelle
	var a := ancre
	if miroir:
		sp.flip_h = true
		a.x = sp.texture.get_width() - 1.0 - ancre.x
	sp.position = pos_profondeur
	sp.offset = (pos_dessin - pos_profondeur) / echelle - a
	if _courante != "":
		sp.set_meta("parcelle", _courante)
	sp.set_meta("decor", true)          # dessin fixe : la neige d'hiver s'y pose (jeu/saisons.gd)
	# 0.11a1 (patine) : deux bâtiments tirés de la même image ne sont plus exactement de la même teinte — un peu plus
	# clair ou plus sombre, un rien plus chaud ou plus froid, toujours pareil au même endroit
	var hh := int(absf(pos_profondeur.x) * 7.0 + absf(pos_profondeur.y) * 13.0)
	var lum := 0.955 + 0.06 * float((hh * 73) % 100) / 100.0
	var chaud := 0.016 * (float((hh * 37) % 100) / 100.0 - 0.5)
	var teinte := Color(lum + chaud, lum, lum - chaud)
	sp.self_modulate = teinte
	sp.set_meta("teinte", teinte)
	objets.add_child(sp)
	return sp


func _poser_ilot(a: Dictionary) -> void:
	var fam: String = a["famille"]
	if fam == "parc":
		_noter("parc (pelouse et allées provisoires)")
		_arbres_dans(a["i"], a["j"], fin_u(a["i"], a["l"]) - bloc_u(a["i"]), fin_v(a["j"], a["h"]) - bloc_v(a["j"]), 9, _graine(a["id"]))
		return
	if fam == "gare":
		_poser_gare(a)
		return
	if fam == "industriel":
		_poser_industrie(a)
		return
	for x in range(a["i"], a["i"] + a["l"]):
		for y in range(a["j"], a["j"] + a["h"]):
			var decor: String = decors.get(Vector2i(x, y), "")
			if decor != "":
				_poser_decor(decor, x, y)
				continue
			var pointe := ecran(bloc_u(x) + 1.0, bloc_v(y) + 1.0)
			if fam == "ouvrier":
				_corons(a, x, y)
			elif ILOTS.has(fam):
				var variante: int = a["variante"]
				if fam == "industriel" and a.has("sous_type"):
					variante = 1          # format 5 : le sous-type remplace la variante
				if variante == 3:
					_noter("3e variante %s (reprise de la 1re)" % fam)
				elif variante == 2:
					_noter("2e variante %s (1re retournée, lumière inversée)" % fam)
				_image(ILOTS[fam]["tex"], pointe, pointe, ILOTS[fam]["bas"], 1.0, variante == 2, Vector2(-1, -1), false)
			elif a.get("lieu", "") == "mairie_place":
				_mairie(x, y)
			else:
				_composer(a, x, y)


# ----------------------------------------------------------------------------- composition des îlots (approche B)
## Graine reproductible d'une parcelle : la même carte donne toujours la même composition.
func _graine(id: String) -> int:
	return absi(id.hash()) + int(carte.get("graine", 0)) * 1013


## Compose un îlot à partir de bâtiments séparés, selon la famille. Les bâtiments sont pour l'instant des
## volumes provisoires ; chaque « type » (immeuble, villa, hôtel…) recevra son dessin, sans changer la
## composition.
func _composer(a: Dictionary, x: int, y: int) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = _graine(a["id"]) + x * 7349 + y * 131
	match a["famille"]:
		"centre":
			_noter("immeubles de centre-ville (planches 1 et 2)")
			_ilot_ferme(r, x, y)
		"bourgeois":
			_noter("villas bourgeoises (planche 3)")
			_villas_dessinees(r, x, y, ["villa_maitre", "villa_flamande", "hotel_particulier", "villa_normande"],
					1 + int(r.randf() < 0.55), 0.85, 3 + r.randi_range(0, 2))
		"touristique":
			if a["i"] + a["l"] == ligne_cote:
				_noter("hôtels et casino du front de mer (planche 3)")
				_hotel(r, x, y)
			elif _face_au_parc.has(Vector2i(x, y)):
				_noter("hôtels et casino du parc (0.18a2)")
				_hotel(r, x, y, _face_au_parc[Vector2i(x, y)])
			else:
				_noter("villas balnéaires (planche 3)")
				_villas_dessinees(r, x, y, ["villa_normande", "villa_balneaire", "chalet", "villa_artdeco"],
						1 + int(r.randf() < 0.7), 0.8, 2 + r.randi_range(0, 2))
		_:
			_noter("îlot " + a["famille"])
			_volume(x, y, Rect2(0.14, 0.14, 0.72, 0.72), 0.2, Color("c0c0c0"))


# ----------------------------------------------------------------------------- quartier ouvrier
## Corons : deux rangées de maisons mitoyennes dos à dos, façades sur les deux rues opposées, potagers entre
## les deux (dessinés au sol). Rangées selon u (façades vers ±v) ou, une fois sur trois, selon v (en miroir).
func _corons(a: Dictionary, x: int, y: int) -> void:
	_noter("corons (planche 4)")
	var r := RandomNumberGenerator.new()
	r.seed = _graine(a["id"]) + x * 7349 + y * 131
	var selon_u := r.randf() < 0.65
	var devant := _rangee_corons(r, "a")
	var derriere := _rangee_corons(r, "b")
	var p1: Array
	var p2: Array
	# 0.14a3 : une boutique à l'angle avant (equip_cases) : la rangée de devant lui cède la place, on retire des maisons
	# au bout jusqu'à tenir dans ce qui reste
	var ta := Vector2.ZERO
	var equip: String = equip_cases.get(Vector2i(x, y), "")
	if equip != "":
		ta = _equip_taille(equip)
		var pied_e := ecran(bloc_u(x) + 1.0, bloc_v(y) + 1.0)
		_image("res://assets/batiments/equip_%s.png" % equip, pied_e, pied_e, EQUIPEMENTS[equip][0], _echelle_equip(equip), false,
				Vector2(EQUIPEMENTS[equip][1], EQUIPEMENTS[equip][2]))
		var reste := 1.0 - (ta.x if selon_u else ta.y)
		var noms: Array = devant["noms"].duplicate()
		var long := func(l: Array) -> float:
			var t := 0.0
			for n in l:
				t += CORONS["coron_" + n][1] * ECHELLE_CORONS * 2.0 / L
			return t
		while noms.size() > 1 and long.call(noms) * 0.92 > reste:
			noms.pop_back()
		devant = {"noms": noms, "f": clampf(reste / long.call(noms), 0.85, 1.08)}
	if selon_u and equip != "":
		p1 = _poser_corons(devant, x, y, Vector2(1.0 - ta.x, 1), Vector2(-1, 0), Vector2.ZERO, false)
		p2 = _poser_corons(derriere, x, y, Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), false)
		potagers[Vector2i(x, y)] = [Rect2(0.03, p2[0], 0.94, 1.0 - p1[0] - p2[0]), true]
	elif equip != "":
		p1 = _poser_corons(devant, x, y, Vector2(1, 1.0 - ta.y), Vector2(0, -1), Vector2.ZERO, true)
		p2 = _poser_corons(derriere, x, y, Vector2(0, 1), Vector2(0, -1), Vector2(1, 0), true)
		potagers[Vector2i(x, y)] = [Rect2(p2[0], 0.03, 1.0 - p1[0] - p2[0], 0.94), false]
	elif selon_u:
		p1 = _poser_corons(devant, x, y, Vector2(1, 1), Vector2(-1, 0), Vector2.ZERO, false)
		p2 = _poser_corons(derriere, x, y, Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), false)
		potagers[Vector2i(x, y)] = [Rect2(0.03, p2[0], 0.94, 1.0 - p1[0] - p2[0]), true]
	else:
		p1 = _poser_corons(devant, x, y, Vector2(1, 1), Vector2(0, -1), Vector2.ZERO, true)
		p2 = _poser_corons(derriere, x, y, Vector2(0, 1), Vector2(0, -1), Vector2(1, 0), true)
		potagers[Vector2i(x, y)] = [Rect2(p2[0], 0.03, 1.0 - p1[0] - p2[0], 0.94), false]
	# un arbre fruitier au fond d'un jardin, parfois
	if r.randf() < 0.5:
		var jr: Rect2 = potagers[Vector2i(x, y)][0]
		_arbre(Vector2(bloc_u(x), bloc_v(y)) + jr.position + jr.size * Vector2(r.randf_range(0.2, 0.8), r.randf_range(0.3, 0.7)),
				r.randi_range(1, 6), 0.55, "verger")


## 0.14a3 : une cité de logements des années cinquante, à la place des corons quand l'îlot ouvrier est bâti en cours
## de partie : deux rangées d'immeubles neufs le long des deux rues, des jardins entre les deux, et à l'angle avant
## l'équipement de la case s'il y en a un (equip_cases).
func _cite(a: Dictionary, x: int, y: int) -> void:
	_noter("cité de logements (0.14a3)")
	var r := RandomNumberGenerator.new()
	r.seed = _graine(a["id"]) + x * 7349 + y * 131
	var ta := Vector2.ZERO
	var equip: String = equip_cases.get(Vector2i(x, y), "")
	if equip != "":
		ta = _equip_taille(equip)
		var pied := ecran(bloc_u(x) + 1.0, bloc_v(y) + 1.0)
		_image("res://assets/batiments/equip_%s.png" % equip, pied, pied, EQUIPEMENTS[equip][0], _echelle_equip(equip), false,
				Vector2(EQUIPEMENTS[equip][1], EQUIPEMENTS[equip][2]))
	cite_en_cours = true
	var devant := _rangee(r, "a", 0.94 - ta.x)
	var derriere := _rangee(r, "b", 0.94)
	cite_en_cours = false
	var p1 := _poser_rangee(devant, x, y, Vector2(0.97 - ta.x, 1), Vector2(-1, 0), Vector2.ZERO, false)
	var p2 := _poser_rangee(derriere, x, y, Vector2(0.97, 0), Vector2(-1, 0), Vector2(0, 1), false)
	potagers[Vector2i(x, y)] = [Rect2(0.03, p2[2], 0.94, 1.0 - p1[2] - p2[2]), true]
	for k in r.randi_range(2, 4):
		_arbre(Vector2(bloc_u(x) + r.randf_range(0.12, 0.88), bloc_v(y) + p2[2] + (1.0 - p1[2] - p2[2]) * r.randf_range(0.3, 0.7)),
				r.randi_range(1, 6), r.randf_range(0.5, 0.65), "cour")


## Suite de maisons qui remplit un côté d'îlot (facteur d'échelle commun entre 0,92 et 1,08). Les commerces
## (estaminet, épicerie) sont rares : au plus un par rangée.
func _rangee_corons(r: RandomNumberGenerator, vue: String) -> Dictionary:
	var poids := {"1": 3.0, "2": 3.0, "3": 2.0, "6": 1.0, "4": 0.5, "5": 0.5}
	var meilleur := {"noms": [], "f": 1.0}
	var ecart := INF
	for essai in 40:
		var noms: Array = []
		var total := 0.0
		var commerce := false
		var avant := ""
		while total < 0.95:
			var n := ""
			for k in 20:
				var t := r.randf() * 10.0
				for c in poids:
					t -= poids[c]
					if t <= 0:
						n = c
						break
				if n == "":
					n = "1"
				if n == avant or (n in ["4", "5"] and commerce):
					continue
				break
			commerce = commerce or n in ["4", "5"]
			avant = n
			noms.append(vue + n)
			total += CORONS["coron_" + vue + n][1] * ECHELLE_CORONS * 2.0 / L
		var f := 1.0 / total
		if f >= 0.92 and f <= 1.08:
			return {"noms": noms, "f": f}
		if absf(f - 1.0) < ecart:
			ecart = absf(f - 1.0)
			meilleur = {"noms": noms, "f": clampf(f, 0.92, 1.08)}
	if meilleur["f"] < 1.0 and meilleur["noms"].size() > 1:
		meilleur["noms"].pop_back()
	return meilleur


## Pose une rangée de corons ; rend [profondeur maximale].
func _poser_corons(rg: Dictionary, x: int, y: int, depart: Vector2, pas: Vector2, recul: Vector2, miroir: bool) -> Array:
	var f: float = rg["f"]
	var p := depart
	var pmax := 0.0
	for n in rg["noms"]:
		var d: Array = CORONS["coron_" + n]
		var w: float = d[1] * ECHELLE_CORONS * f * 2.0 / L
		var pr: float = d[2] * ECHELLE_CORONS * f * 2.0 / L
		var pied := ecran(bloc_u(x) + p.x + recul.x * pr, bloc_v(y) + p.y + recul.y * pr)
		var sp := _image("res://assets/batiments/coron_%s.png" % n, pied, pied, d[0], ECHELLE_CORONS * f, miroir, Vector2(d[1], d[2]))
		if miroir:
			sp.modulate = Color(0.88, 0.88, 0.9)
		pmax = maxf(pmax, pr)
		p += pas * w
	return [pmax]


## Centre-ville : rangées d'immeubles mitoyens dessinés (planche 1) sur les quatre côtés, cour au milieu.
## Devant et à droite on voit les façades sur rue (vues « a ») ; derrière et à gauche, le côté cour (vues « b »).
## Les rangées orientées selon v utilisent les mêmes dessins en miroir.
func _ilot_ferme(r: RandomNumberGenerator, x: int, y: int) -> void:
	# angle avant (le carrefour face au joueur) : bâtiment d'angle à deux façades, souvent
	var angle := _angle(r)
	if Vector2i(x, y) == case_banque:
		angle = "banque"
	var ta := Vector2.ZERO
	var lieu: String = lieux_cases.get(Vector2i(x, y), "")
	var equip: String = equip_cases.get(Vector2i(x, y), "")
	if lieu != "":
		ta = _lieu_taille(lieu)
		_poser_lieu(lieu, x, y)
	elif equip != "":
		ta = _equip_taille(equip)
		_noter("équipements de quartier (0.10a11)")
		var pied := ecran(bloc_u(x) + 1.0, bloc_v(y) + 1.0)
		_image("res://assets/batiments/equip_%s.png" % equip, pied, pied, EQUIPEMENTS[equip][0], _echelle_equip(equip), false,
				Vector2(EQUIPEMENTS[equip][1], EQUIPEMENTS[equip][2]))
	elif angle != "":
		ta = _monument_taille(angle, ECHELLE_CENTRE)
		var sp := _monument(angle, x, y, Vector2(1, 1), ECHELLE_CENTRE)
		if angle == "banque":
			_marquer(sp, "banquier")
	var devant := _rangee(r, "a", 1.0 - ta.x)
	var derriere := _rangee(r, "b", 1.0)
	# devant : façades vers +v, posées de u = 1 vers u = 0 ; derrière : façades vers -v, côté cour visible
	var p1 := _poser_rangee(devant, x, y, Vector2(1.0 - ta.x, 1), Vector2(-1, 0), Vector2.ZERO, false)
	var p2 := _poser_rangee(derriere, x, y, Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), false)
	var d_angle: float = ta.y if angle != "" else p1[0]
	# côtés : entre les rangées de devant et de derrière
	var droite := _rangee(r, "a", 1.0 - d_angle - p2[0])
	var gauche := _rangee(r, "b", 1.0 - p1[1] - p2[1])
	var p3 := _poser_rangee(droite, x, y, Vector2(1, 1.0 - d_angle), Vector2(0, -1), Vector2.ZERO, true)
	var p4 := _poser_rangee(gauche, x, y, Vector2(0, 1.0 - p1[1]), Vector2(0, -1), Vector2(1, 0), true)
	# un arbre dans la cour quand elle est assez grande
	var cour := Rect2(p4[2], p2[2], 1.0 - p3[2] - p4[2], 1.0 - p1[2] - p2[2])
	if cour.size.x > 0.3 and cour.size.y > 0.3:
		for k in r.randi_range(1, 3):
			var q := cour.grow(-0.09)
			_arbre(Vector2(bloc_u(x), bloc_v(y)) + q.position + Vector2(r.randf() * q.size.x, r.randf() * q.size.y),
					r.randi_range(1, 6), r.randf_range(0.5, 0.65), "cour")


## Bâtiment d'angle tiré au sort (ou rien) : café et immeuble d'angle courants, banque et magasin Art déco
## limités à deux chacun.
func _angle(r: RandomNumberGenerator) -> String:
	if epoque_ilot == "moderne":               # 0.15a1 : après 1962, l'angle reste souvent libre, ou reçoit l'immeuble à toit plat
		return "recon_angle_b" if r.randf() < 0.35 else ""
	if epoque_ilot == "reconstruction":
		return "" if r.randf() > 0.7 else ("recon_angle" if r.randf() < 0.5 else "recon_angle_b")
	if r.randf() > 0.65:
		return ""
	var t := r.randf()
	if case_banque.x >= 0 and t >= 0.75 and t < 0.88:
		t = 0.5                                # la banque a déjà son îlot
	var nom := "cafe_angle" if t < 0.4 else ("immeuble_angle" if t < 0.75 else ("banque" if t < 0.88 else "angle_artdeco"))
	if nom in ["banque", "angle_artdeco"] and _uniques.get(nom, 0) >= 2:
		nom = "immeuble_angle"
	_uniques[nom] = _uniques.get(nom, 0) + 1
	return nom


## Choisit une suite d'immeubles dont les largeurs remplissent la longueur, à un facteur d'échelle près
## (entre 0,9 et 1,1, le même pour toute la rangée). Rend {noms, f}.
func _rangee(r: RandomNumberGenerator, vue: String, longueur: float) -> Dictionary:
	var meilleur := {"noms": [], "f": 1.0}
	var ecart := INF
	for essai in 30:
		var noms: Array = []
		var total := 0.0
		var avant := ""
		while total < longueur * 0.95:
			var n := ""
			while true:
				if epoque_ilot == "moderne":                 # 0.15a1 : les immeubles des années 60 et 70 ; la barre, profonde, dans les cités seulement
					n = "m%d" % r.randi_range(1 if cite_en_cours else 2, 5)
					if n != avant and not (n == "m4" and cite_en_cours):
						break
					continue
				if epoque_ilot == "reconstruction":          # 0.14a3 : les six immeubles neufs, jamais deux pareils côte à côte
					n = "r%d" % r.randi_range(1, 6)
					if n != avant:
						break
					continue
				n = "%s%d" % [vue, r.randi_range(1, 7 if vue == "a" else 6)]
				# la boulangerie reste rare, la poste unique, et jamais deux fois le même immeuble côte à côte
				if n == "a7" and (_uniques.get("a7", 0) > 0 or noms.has("a7") or r.randf() < 0.6):
					continue
				if n != avant and not (n == "a2" and r.randf() < 0.5):
					break
			noms.append(n)
			total += _largeur(n)
			avant = n
		var f := longueur / total
		if f >= 0.9 and f <= 1.1:
			return {"noms": noms, "f": f}
		if absf(f - 1.0) < ecart:
			ecart = absf(f - 1.0)
			meilleur = {"noms": noms, "f": clampf(f, 0.9, 1.1)}
	# en dernier recours : rangée réduite, avec un passage libre au bout
	if meilleur["f"] < 1.0 and meilleur["noms"].size() > 1:
		meilleur["noms"].pop_back()
		var total := 0.0
		for n in meilleur["noms"]:
			total += _largeur(n)
		meilleur["f"] = minf(1.1, longueur / total)
	return meilleur


## Largeur de façade d'un immeuble du centre, en côtés d'îlot, à l'échelle 1.
func _largeur(n: String) -> float:
	return CENTRE[n][1] * ECHELLE_CENTRE * 2.0 / L


## Pose une rangée depuis « depart » (coin au sol du premier immeuble, dans la case), en avançant selon « pas ».
## « recul » donne où se trouve l'ancre par rapport à l'alignement de façade (selon la profondeur de l'immeuble).
## Rend [profondeur du premier, profondeur du dernier, profondeur maximale].
func _poser_rangee(rg: Dictionary, x: int, y: int, depart: Vector2, pas: Vector2, recul: Vector2, miroir: bool) -> Array:
	var f: float = rg["f"]
	var p := depart
	var profondeurs: Array[float] = []
	for n in rg["noms"]:
		var d: Array = CENTRE[n]
		var w: float = d[1] * ECHELLE_CENTRE * f * 2.0 / L
		var pr: float = d[2] * ECHELLE_CENTRE * f * 2.0 / L
		var coin := p + recul * pr
		var pied := ecran(bloc_u(x) + coin.x, bloc_v(y) + coin.y)
		var sp := _image("res://assets/batiments/centre_%s.png" % n, pied, pied, d[0], ECHELLE_CENTRE * f, miroir, Vector2(d[1], d[2]))
		if miroir:
			# le dessin est éclairé par la gauche : en miroir, la face éclairée passe à droite. On l'assombrit un
			# peu pour que la façade tournée vers le bas à droite reste à l'ombre, comme les autres volumes.
			sp.modulate = Color(0.88, 0.88, 0.9)
		profondeurs.append(pr)
		_uniques[n] = _uniques.get(n, 0) + 1
		p += pas * w
	if profondeurs.is_empty():
		return [0.0, 0.0, 0.0]
	return [profondeurs[0], profondeurs[-1], profondeurs.max()]


func _villas(r: RandomNumberGenerator, x: int, y: int, n: int, mur: Color, couv: Color, hmin: float, hmax: float) -> void:
	var places := [Rect2(0.12, 0.14, 0.36, 0.30), Rect2(0.54, 0.52, 0.32, 0.30), Rect2(0.56, 0.12, 0.30, 0.34),
			Rect2(0.12, 0.56, 0.34, 0.30)]
	for k in places.size():
		var j := r.randi_range(k, places.size() - 1)
		var t: Rect2 = places[k]
		places[k] = places[j]
		places[j] = t
	for k in n:
		var rect: Rect2 = places[k]
		rect.position += Vector2(r.randf_range(-0.04, 0.04), r.randf_range(-0.04, 0.04))
		var long_u := rect.size.x >= rect.size.y
		_volume(x, y, rect, r.randf_range(hmin, hmax), mur.darkened(r.randf_range(0.0, 0.08)), "u" if long_u else "v",
				r.randf_range(0.08, 0.12), couv)


## Front de mer : deux grands hôtels façade vers la mer (côté +u, dessin en miroir), ou le casino sur une
## seule case ; une villa et des arbres à l'arrière.
func _hotel(r: RandomNumberGenerator, x: int, y: int, vers_v := false) -> void:
	var occupe: Array[Rect2] = []
	if vers_v:                               # 0.18a2 : le parc est du côté +v, façades sans miroir
		if Vector2i(x, y) == _case_casino:
			var t := _monument_taille("casino", 1.2)
			occupe.append(_poser_bat("casino", x, y, Vector2(0.5 + t.x / 2, 0.97), 1.2, false))
		else:
			for fin in [0.50, 0.99]:
				occupe.append(_poser_bat("grand_hotel", x, y, Vector2(fin, 0.97), 1.0, false))
	elif Vector2i(x, y) == _case_casino:
		var t := _monument_taille("casino", 1.2)
		occupe.append(_poser_bat("casino", x, y, Vector2(0.97, 0.5 + t.x / 2), 1.2, true))
	else:
		for fin in [0.50, 0.99]:
			occupe.append(_poser_bat("grand_hotel", x, y, Vector2(0.97, fin), 1.0, true))
	if r.randf() < 0.6:
		var nom: String = ["villa_balneaire", "chalet", "villa_normande"][r.randi_range(0, 2)]
		var t := _monument_taille(nom, 0.55)
		occupe.append(_poser_bat(nom, x, y, Vector2(0.08, 0.10) + t, 0.55, false))
	_arbres_hors(r, x, y, occupe, 2)


## Villas isolées dans leur jardin : une au milieu, ou deux côte à côte à l'écran, tirées
## dans la liste, parfois en miroir ; puis des arbres qui évitent les maisons.
func _villas_dessinees(r: RandomNumberGenerator, x: int, y: int, liste: Array, n: int, e: float, arbres: int) -> void:
	var noms := liste.duplicate()
	for k in range(noms.size() - 1, 0, -1):
		var j := r.randi_range(0, k)
		var t = noms[k]
		noms[k] = noms[j]
		noms[j] = t
	var occupe: Array[Rect2] = []
	for k in n:
		var nom: String = noms[k % noms.size()]
		var miroir := r.randf() < 0.5
		var t := _monument_taille(nom, e)
		if miroir:
			t = Vector2(t.y, t.x)
		var coin: Vector2
		if n == 1:
			coin = Vector2(0.5, 0.5) + t / 2 + Vector2(r.randf_range(-0.06, 0.06), r.randf_range(-0.06, 0.06))
		elif k == 0:
			coin = Vector2(0.92, 0.08 + t.y)      # à droite à l'écran
		else:
			coin = Vector2(0.08 + t.x, 0.92)      # à gauche à l'écran : les deux maisons côte à côte
		occupe.append(_poser_bat(nom, x, y, coin, e, miroir))
	_arbres_hors(r, x, y, occupe, arbres)


## Pose un bâtiment isolé ; rend son emprise dans la case. En miroir, la face gauche du dessin longe v.
func _poser_bat(nom: String, x: int, y: int, coin: Vector2, e: float, miroir: bool) -> Rect2:
	_monument(nom, x, y, coin, e, miroir)
	var t := _monument_taille(nom, e)
	if miroir:
		t = Vector2(t.y, t.x)
	return Rect2(coin - t, t)


## Arbres de jardin, hors des emprises des maisons (avec une marge).
func _arbres_hors(r: RandomNumberGenerator, x: int, y: int, occupe: Array[Rect2], n: int) -> void:
	var poses := 0
	for essai in 30:
		if poses >= n:
			break
		var p := Vector2(r.randf_range(0.08, 0.92), r.randf_range(0.08, 0.92))
		var libre := true
		for o in occupe:
			if o.grow(0.06).has_point(p):
				libre = false
		if libre:
			_arbre(Vector2(bloc_u(x), bloc_v(y)) + p, r.randi_range(1, 6), r.randf_range(0.6, 0.85), "jardin")
			poses += 1


## Arbres posés au hasard (reproductible) dans un rectangle partant du coin de la case (x, y).
func _arbres_dans(x: int, y: int, lu: float, lv: float, n: int, graine: int) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = graine
	for k in n:
		var u := bloc_u(x) + r.randf_range(0.10, lu - 0.10)
		var v := bloc_v(y) + r.randf_range(0.10, lv - 0.10)
		_arbre(Vector2(u, v), r.randi_range(1, 6), r.randf_range(0.65, 0.95), "parc")


## 0.11a6 : les arbres viennent d'une planche de GPT (outils/arbres/decouper.py) — 1 tilleul, 2 platane, 3 marronnier,
## 4 peuplier, 5 pommier, 6 bouleau — et chaque lieu a ses essences : des platanes le long des boulevards, des tilleuls
## le long des avenues, des pommiers au fond des jardins ouvriers. Le tirage `k` (1 à 6) ne change pas : la ville reste
## la même, seul le choix de l'image suit le lieu. En petite échelle, c'est un massif d'arbustes.
const ESSENCES := {
	"": [1, 2, 3, 4, 5, 6],
	"parc": [1, 2, 3, 3, 1, 6],
	"jardin": [1, 6, 3, 4, 5, 6],
	"cour": [1, 6, 5, 6, 5, 1],
	"verger": [5, 5, 5, 5, 5, 5],
	"boulevard": [2, 2, 2, 2, 2, 2],
	"avenue": [1, 1, 1, 1, 1, 1],
	"place": [2, 2, 2, 2, 2, 2],
}


func _arbre(p: Vector2, k: int, echelle: float, lieu := "") -> void:
	var pied := ecran(p.x, p.y)
	if echelle <= 0.35:
		_image("res://assets/campagne/arbre_buisson.png", pied, pied, Vector2(100, 248), echelle * 1.35)
		_ombre_ronde(pied, 62.0 * echelle)
		return
	k = ESSENCES.get(lieu, ESSENCES[""])[clampi(k, 1, 6) - 1]
	_image("res://assets/campagne/arbre_%d.png" % k, pied, pied, Vector2(100, 248), echelle)
	_ombre_ronde(pied, 62.0 * echelle)


# ----------------------------------------------------------------------------- places, squares, jardins
## Emprise au sol d'un bâtiment de la planche 2 (face gauche selon u, face droite selon v), en côtés d'îlot.
func _monument_taille(nom: String, echelle: float) -> Vector2:
	var d: Array = MONUMENTS[nom]
	return Vector2(d[1], d[2]) * echelle * 2.0 / L


## Pose un bâtiment de la planche 2 ; « coin » est son coin avant au sol, dans la case (x, y).
func _monument(nom: String, x: int, y: int, coin: Vector2, echelle: float, miroir := false) -> Sprite2D:
	var pied := ecran(bloc_u(x) + coin.x, bloc_v(y) + coin.y)
	var sp := _image("res://assets/batiments/%s.png" % nom, pied, pied, MONUMENTS[nom][0], echelle, miroir, Vector2(MONUMENTS[nom][1], MONUMENTS[nom][2]))
	var t := _monument_taille(nom, echelle)
	var emprise := Vector2(t.y, t.x) if miroir else t          # retourné : les deux faces échangent leur largeur
	obstacles.append(Rect2(Vector2(bloc_u(x), bloc_v(y)) + coin - emprise, emprise))
	if miroir:
		sp.modulate = Color(0.88, 0.88, 0.9)
	return sp


## Hôtel de ville avec beffroi, façade tournée vers la place quand elle est devant (côté +v ou +u).
func _mairie(x: int, y: int) -> void:
	_noter("hôtel de ville (planche 2) et ses jardins")
	var e := 0.8
	var t := _monument_taille("mairie", e)
	var c := Vector2i(x, y)
	var rot: bool = decors.get(c + Vector2i(1, 0), "") == "place"     # façade vers +u : tout le plan tourne
	if rot:
		_marquer(_monument("mairie", x, y, Vector2(0.88, 0.5 + t.x / 2), e, true), "maire")
	else:
		_marquer(_monument("mairie", x, y, Vector2(0.5 + t.x / 2, 0.88), e), "maire")
	# plan dans le repère de la façade (u le long de la façade, v vers la rue)
	var b0 := 0.5 - t.x / 2
	var b1 := 0.5 + t.x / 2
	var dos := 0.88 - t.y
	_amenager("pelouse", x, y, Rect2(0.03, 0.03, 0.94, 0.94), rot)
	_amenager("parvis", x, y, Rect2(b0 - 0.08, 0.86, t.x + 0.16, 0.12), rot)
	_amenager("allee", x, y, Rect2(0.46, 0.06, 0.08, dos - 0.04), rot)
	_amenager("allee", x, y, Rect2(0.06, 0.06, 0.88, 0.05), rot)
	_amenager("allee", x, y, Rect2(0.06, dos - 0.06, 0.88, 0.05), rot)
	if dos - 0.20 > 0.10:
		_amenager("parterre", x, y, Rect2(0.10, 0.14, 0.33, dos - 0.23), rot)
		_amenager("parterre", x, y, Rect2(0.57, 0.14, 0.33, dos - 0.23), rot)
	_amenager("parterre", x, y, Rect2(0.05, dos + 0.02, b0 - 0.10, 0.80 - dos), rot)
	_amenager("parterre", x, y, Rect2(b1 + 0.05, dos + 0.02, 0.95 - b1 - 0.10, 0.80 - dos), rot)
	_amenager("haie", x, y, Rect2(0.03, 0.03, 0.94, 0.025), rot)
	_amenager("haie", x, y, Rect2(0.03, 0.03, 0.025, 0.83), rot)
	_amenager("haie", x, y, Rect2(0.945, 0.03, 0.025, 0.83), rot)
	var r := RandomNumberGenerator.new()
	r.seed = x * 3571 + y * 2909
	for p in [Vector2(0.10, 0.10), Vector2(0.90, 0.10)]:
		_arbre_local(x, y, p, rot, r.randi_range(1, 6), 0.7)
	# arbustes taillés : aux angles des parterres et de part et d'autre de l'entrée
	for p in [Vector2(0.44, 0.14), Vector2(0.56, 0.14), Vector2(0.44, dos - 0.09), Vector2(0.56, dos - 0.09),
			Vector2(b0 - 0.05, 0.93), Vector2(b1 + 0.05, 0.93), Vector2(0.08, 0.82), Vector2(0.92, 0.82)]:
		_arbre_local(x, y, p, rot, r.randi_range(1, 6), 0.3)


## Pose un arbre (ou un arbuste, en petite échelle) en coordonnées de case, éventuellement dans le repère tourné.
# ----------------------------------------------------------------------------- bâtiments des interlocuteurs (0.10a3)
## Cases d'angle des bâtiments des interlocuteurs, parmi les îlots du centre (ni décor, ni mairie) : l'avocat au plus
## près de la mairie, le journal et l'agence de réclame ensuite, le détective au plus loin, la maison des syndicats du
## côté du quartier ouvrier. Deux bâtiments ne sont jamais voisins. Même carte, mêmes cases.
func _choisir_lieux() -> void:
	lieux_cases.clear()
	lieux.clear()
	var m := _case_mairie()
	var cand: Array = []
	var ouvriers := Vector2.ZERO
	var n_ouv := 0
	for c in urbain:
		var a: Dictionary = urbain[c]
		if a.get("famille", "") == "ouvrier":
			ouvriers += Vector2(c)
			n_ouv += 1
		if a.get("famille", "") == "centre" and decors.get(c, "") == "" and a.get("lieu", "") != "mairie_place":
			cand.append(c)
	if cand.is_empty():
		return
	var cle := func(c: Vector2i, vers: Vector2) -> float:
		return Vector2(c).distance_to(vers) * 1000.0 + c.x * 31 + c.y
	var vers_mairie := Vector2(m)
	cand.sort_custom(func(p, q): return cle.call(p, vers_mairie) < cle.call(q, vers_mairie))
	var pris: Array = []
	# 0.18a2 : dans une ville sans mer, chacun a sa place, quitte à être voisins quand le centre est petit
	var ecarts: Array = [2, 1] if carte.has("reserve") else [2]
	case_banque = Vector2i(-1, -1)
	if carte.has("reserve"):
		for c in cand:
			if urbain[c]["l"] * urbain[c]["h"] == 1:
				case_banque = c
				pris.append(c)
				break
	var libre := func(c: Vector2i, ecart: int) -> bool:
		for p in pris:
			if maxi(absi(p.x - c.x), absi(p.y - c.y)) < ecart:
				return false
		return true
	var poser := func(nom: String, liste: Array) -> void:
		for e in ecarts:
			for c in liste:
				if libre.call(c, e):
					lieux_cases[c] = nom
					pris.append(c)
					return
	poser.call("avocat", cand)
	poser.call("journal", cand)
	poser.call("agence_reclame", cand)
	var inverse := cand.duplicate()
	inverse.reverse()
	poser.call("detective", inverse)
	var vers_ouvriers := ouvriers / n_ouv if n_ouv > 0 else Vector2(gw, gh) - vers_mairie
	var par_ouvriers := cand.duplicate()
	par_ouvriers.sort_custom(func(p, q): return cle.call(p, vers_ouvriers) < cle.call(q, vers_ouvriers))
	poser.call("syndicats", par_ouvriers)
	# 0.10a11 : les équipements de quartier, aux angles restés libres, jamais voisins entre eux : le cinéma et le
	# kiosque près de la mairie, la caserne ensuite, l'école et le garage côté quartiers d'habitation et ouvriers,
	# la station-service au bord du centre
	equip_cases.clear()
	var libres := cand.filter(func(c): return not lieux_cases.has(c))
	var poses: Array = []
	var poser_e := func(nom: String, liste: Array) -> void:
		for e in ecarts:
			for c in liste:
				if lieux_cases.has(c) or equip_cases.has(c) or c == case_banque:
					continue
				var ok := true
				for p in poses:
					if maxi(absi(p.x - c.x), absi(p.y - c.y)) < e:
						ok = false
				if ok:
					equip_cases[c] = nom
					poses.append(c)
					return
	poser_e.call("cinema", libres)
	poser_e.call("kiosque", libres)
	poser_e.call("caserne", libres)
	poser_e.call("ecole", par_ouvriers)
	poser_e.call("garage", par_ouvriers)
	var loin := libres.duplicate()
	loin.reverse()
	poser_e.call("station_service", loin)
	# 0.14a3 : quatre commerces de 1950 qui se moderniseront (jeu/vieillir.gd), à l'angle avant de quatre îlots de
	# corons répartis dans le quartier ouvrier (toujours les mêmes : la ville ne change pas d'une partie à l'autre)
	var ouv: Array = []
	for c: Vector2i in urbain:
		if urbain[c].get("famille", "") == "ouvrier" and not urbain[c].has("usage") and not decors.has(c) and not lieux_cases.has(c):
			ouv.append(c)
	ouv.sort()
	var boutiques := ["cafe", "boulangerie", "epicerie", "atelier"]
	if ouv.size() >= 8:
		for k in boutiques.size():
			equip_cases[ouv[(2 * k + 1) * ouv.size() / 8]] = boutiques[k]


func _echelle_equip(nom: String) -> float:
	var d: Array = EQUIPEMENTS[nom]
	return ECHELLE_CENTRE * 309.0 * float(d[3]) / (d[1] + d[2])


func _equip_taille(nom: String) -> Vector2:
	var d: Array = EQUIPEMENTS[nom]
	return Vector2(d[1], d[2]) * _echelle_equip(nom) * 2.0 / L


func _echelle_lieu(nom: String) -> float:
	var d: Array = LIEUX[nom]
	return ECHELLE_CENTRE * 309.0 / (d[1] + d[2])      # l'emprise d'un café d'angle (planche 2)


func _lieu_taille(nom: String) -> Vector2:
	var d: Array = LIEUX[nom]
	return Vector2(d[1], d[2]) * _echelle_lieu(nom) * 2.0 / L


func _poser_lieu(nom: String, x: int, y: int) -> void:
	_noter("bâtiments des interlocuteurs (0.10a3)")
	var pied := ecran(bloc_u(x) + 1.0, bloc_v(y) + 1.0)
	_marquer(_image("res://assets/batiments/interloc_%s.png" % nom, pied, pied, LIEUX[nom][0], _echelle_lieu(nom), false, Vector2(LIEUX[nom][1], LIEUX[nom][2])), PERSO_LIEU[nom])


## Un bâtiment où l'on rencontre un interlocuteur : on le touche, sa fenêtre s'ouvre (jeu/carte.gd).
func _marquer(sp: Sprite2D, perso: String) -> void:
	sp.set_meta("interlocuteur", perso)
	if not lieux.has(perso):
		lieux[perso] = sp


func _arbre_local(x: int, y: int, p: Vector2, rot: bool, k: int, echelle: float) -> void:
	if rot:
		p = Vector2(p.y, p.x)
	_arbre(Vector2(bloc_u(x), bloc_v(y)) + p, k, echelle, "parc")


## Aménagement dessiné au sol (allée, pelouse, parterre, haie, parvis, parking), rectangle en coordonnées de case.
func _amenager(type: String, x: int, y: int, r: Rect2, rot := false, detail = null) -> void:
	if rot:
		r = Rect2(r.position.y, r.position.x, r.size.y, r.size.x)
	if r.size.x <= 0.0 or r.size.y <= 0.0:
		return
	amenagements.append([type, Rect2(Vector2(bloc_u(x), bloc_v(y)) + r.position, r.size), detail])


## Parking : rangées de places tracées ; les voitures garées viennent ensuite du parc roulant du quartier
## (carte.gd) ou, en démonstration, au hasard. « selon_u » : les voitures sont garées dans l'axe u.
func _parking(x: int, y: int, r: Rect2, selon_u: bool, q: String) -> void:
	var largeur := 0.10                       # 2,8 m
	var profondeur := 0.18                    # 5 m
	var rangees: Array = []
	var epaisseur := r.size.x if selon_u else r.size.y
	if epaisseur >= 2.0 * profondeur + 0.12:
		rangees = [0.0, epaisseur - profondeur]
	elif epaisseur >= profondeur:
		rangees = [0.0]
	var places: Array = []
	for d0 in rangees:
		var longueur := r.size.y if selon_u else r.size.x
		var n := int(floor((longueur - 0.02) / largeur))
		for k in n:
			var centre: Vector2
			if selon_u:
				centre = r.position + Vector2(d0 + profondeur / 2.0, 0.01 + (k + 0.5) * largeur)
			else:
				centre = r.position + Vector2(0.01 + (k + 0.5) * largeur, d0 + profondeur / 2.0)
			places.append(centre)
			stationnements.append({"p": Vector2(bloc_u(x), bloc_v(y)) + centre, "flip": selon_u, "q": q})
	_amenager("parking", x, y, r, false, {"selon_u": selon_u, "rangees": rangees, "largeur": largeur,
			"profondeur": profondeur})
	if demo:
		for s in stationnements.slice(stationnements.size() - places.size()):
			if _rng.randf() < 0.6:
				var sp := Sprite2D.new()
				var marque := "minerva" if _rng.randf() < 0.55 else "montclair"
				sp.texture = load("res://assets/voitures/%s_%s.png" % [marque, CORPS[_rng.randi_range(0, 3)]])
				sp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
				sp.scale = Vector2.ONE * VOITURE
				sp.flip_h = s["flip"]
				sp.position = ecran(s["p"].x, s["p"].y)
				objets.add_child(sp)


func _poser_decor(decor: String, x: int, y: int) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = x * 92821 + y * 68917
	match decor:
		"place":
			_noter("place du marché : halle et monument aux morts (planche 2)")
			for coin in [Vector2(0.10, 0.10), Vector2(0.90, 0.10), Vector2(0.10, 0.90), Vector2(0.5, 0.08), Vector2(0.08, 0.5)]:
				_arbre(Vector2(bloc_u(x), bloc_v(y)) + coin, r.randi_range(1, 6), 0.75, "place")
				obstacles.append(Rect2(Vector2(bloc_u(x), bloc_v(y)) + coin - Vector2(0.035, 0.035), Vector2(0.07, 0.07)))
			# la colonne d'affichage que jeu/mobilier.gd pose sur la place
			obstacles.append(Rect2(Vector2(bloc_u(x), bloc_v(y)) + Vector2(0.86, 0.62) - Vector2(0.03, 0.03), Vector2(0.06, 0.06)))
			var t := _monument_taille("halle", 1.1)
			_monument("halle", x, y, Vector2(0.42 + t.x / 2, 0.38 + t.y / 2), 1.1)
			_monument("monument", x, y, Vector2(0.95, 0.95), 0.5)
			# la place sert aussi de parking : une rangée le long du bord avant
			_parking(x, y, Rect2(0.06, 0.74, 0.62, 0.19), false, "centre")
		"eglise":
			_noter("église (planche 2)")
			var t := _monument_taille("eglise", 1.4)
			var b0 := 0.5 - t.x / 2
			var b1 := 0.5 + t.x / 2
			var av := 0.80
			_monument("eglise", x, y, Vector2(b1, av), 1.4)
			# enclos : pelouses et allée de ceinture, parvis devant, haie et arbustes
			_amenager("pelouse", x, y, Rect2(0.03, 0.03, 0.94, av - 0.01))
			_amenager("allee", x, y, Rect2(b0 - 0.07, 0.05, 0.05, av - 0.03))
			_amenager("allee", x, y, Rect2(b1 + 0.02, 0.05, 0.05, av - 0.03))
			_amenager("allee", x, y, Rect2(b0 - 0.07, 0.03, t.x + 0.14, 0.05))
			_amenager("parvis", x, y, Rect2(0.03, av, 0.94, 0.17))
			_amenager("parterre", x, y, Rect2(0.05, 0.10, b0 - 0.14, av - 0.16))
			_amenager("parterre", x, y, Rect2(b1 + 0.09, 0.10, 0.95 - b1 - 0.14, av - 0.16))
			_amenager("haie", x, y, Rect2(0.03, 0.03, 0.025, av - 0.02))
			_amenager("haie", x, y, Rect2(0.945, 0.03, 0.025, av - 0.02))
			for coin in [Vector2(0.10, 0.10), Vector2(0.90, 0.10), Vector2(0.10, 0.92), Vector2(0.90, 0.92)]:
				_arbre(Vector2(bloc_u(x), bloc_v(y)) + coin, r.randi_range(1, 6), 0.7, "parc")
			for p in [Vector2(b0 - 0.10, av - 0.05), Vector2(b1 + 0.10, av - 0.05), Vector2(0.10, 0.45), Vector2(0.90, 0.45),
					Vector2(b0 - 0.10, 0.30), Vector2(b1 + 0.10, 0.30)]:
				_arbre(Vector2(bloc_u(x), bloc_v(y)) + p, r.randi_range(1, 6), 0.3)
		"square":
			_noter("square")
			_arbres_dans(x, y, 1.0, 1.0, 5, r.randi())
		"jardin":
			_arbres_dans(x, y, 1.0, 1.0, 3, r.randi())
		"jardins":
			_noter("jardins ouvriers (cabanes provisoires)")
			for k in 3:
				_volume(x, y, Rect2(0.12 + k * 0.30, 0.10 + r.randf_range(0, 0.6), 0.07, 0.06), 0.05, Color("8d7a62"), "u", 0.03, Color("5e5650"))
			_arbre(Vector2(bloc_u(x) + 0.85, bloc_v(y) + 0.85), r.randi_range(1, 6), 0.7)
		"terrain_vague":
			_noter("terrain vague")
			_volume(x, y, Rect2(0.55, 0.30, 0.12, 0.10), 0.04, Color("7d6a58"))
			_volume(x, y, Rect2(0.30, 0.62, 0.08, 0.08), 0.03, Color("6c6258"))


## Volume posé dans la case (x, y) ; r est son emprise dans la case, en côtés d'îlot.
func _volume(x: int, y: int, r: Rect2, hauteur: float, couleur: Color, toit := "plat", hauteur_toit := 0.0,
		couleur_toit := Color("5d6066"), rdc := Color.TRANSPARENT, toit_colore := false) -> void:
	var v := preload("res://ville/volume.gd").new()
	var u0 := bloc_u(x) + r.position.x
	var v0 := bloc_v(y) + r.position.y
	var sud := ecran(u0 + r.size.x, v0 + r.size.y)
	v.position = sud
	v.nord = ecran(u0, v0) - sud
	v.est = ecran(u0 + r.size.x, v0) - sud
	v.ouest = ecran(u0, v0 + r.size.y) - sud
	v.hauteur = hauteur * L
	v.couleur = couleur
	v.toit = toit
	v.hauteur_toit = hauteur_toit * L
	v.couleur_toit = couleur_toit
	v.rdc = rdc
	v.toit_colore = toit_colore
	if _courante != "":
		v.set_meta("parcelle", _courante)
	objets.add_child(v)


func _concessions_occupees() -> Dictionary:
	# Sans partie en cours : la meilleure adresse de chaque quartier à Minerva, la deuxième à Montclair
	# dans trois quartiers, le reste à vendre.
	var res := {}
	for q in QUARTIERS:
		var lots: Array = []
		for a in parcelles:
			if a.get("usage", "") == "concession" and a["quartier"] == q:
				lots.append(a)
		lots.sort_custom(func(x, y): return x["valeur"] > y["valeur"])
		if lots.size() > 0:
			res[lots[0]["id"]] = "minerva"
		if lots.size() > 1 and q in ["centre", "bourgeois", "touristique"]:
			res[lots[1]["id"]] = "montclair"
	return res


## Couleurs des marques pour la scène d'essai (en jeu : jeu/style.gd).
const COULEURS_DEMO := {"minerva": Color("2f5d46"), "montclair": Color("2b4a7a"), "adler": Color("6e2f55")}
## Enseigne de la concession, en pixels de son dessin : centre, direction, demi-longueur et demi-hauteur utiles.
const ENSEIGNE := {"centre": Vector2(448.0, 232.5), "dir": Vector2(0.949, -0.314), "demi_l": 78.0, "demi_h": 15.0}
## Pied du mât du drapeau, à l'angle du toit.
const MAT := Vector2(573.0, 197.0)


func _poser_concession(a: Dictionary, marque: String) -> void:
	var sp := poser_concession(a, COULEURS_DEMO.get(marque, Color("2f5d46")), marque.capitalize(),
			load("res://assets/voitures_marque/%s_berline.png" % marque))
	sp.set_meta("marque", marque)


## Nom de la marque écrit sur l'enseigne, dans l'axe de la façade.
class _Enseigne:
	extends Node2D
	var texte := ""
	var police: Font
	var demi_l := 78.0
	var demi_h := 15.0
	var encre := Color("f8f3e8")

	func _draw() -> void:
		if texte == "" or police == null:
			return
		var taille := 26
		var w := police.get_string_size(texte, HORIZONTAL_ALIGNMENT_LEFT, -1, taille).x
		var f := minf(1.0, 2.0 * demi_l / maxf(1.0, w))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(f, f))
		draw_string(police, Vector2(-w / 2.0, taille * 0.36), texte, HORIZONTAL_ALIGNMENT_LEFT, -1, taille, encre)


static var _police_enseigne: Font


static func police_enseigne() -> Font:
	if _police_enseigne == null:
		var f := FontVariation.new()
		f.base_font = load("res://assets/polices/Bitter.ttf")
		f.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 700}
		_police_enseigne = f
	return _police_enseigne


## Concession sur un terrain ; voiture en vitrine si tex est donnée. Renvoie le dessin, à retirer avec queue_free().
## La concession porte la couleur de sa marque : bandeau, enseigne (avec le nom) et liserés repeints, drapeau
## à l'angle du toit.
func poser_concession(a: Dictionary, couleur: Color, nom: String, tex: Texture2D, epoque: int = 1950) -> Sprite2D:
	var ep: Dictionary = CONC_EPOQUES[epoque]
	var centre := centre_parcelle(a)
	var pointe := ecran(bloc_u(a["i"]) + 1.0, bloc_v(a["j"]) + 1.0)
	var e: float = CONC["echelle"]
	var avant := _courante
	_courante = a["id"]
	var sp := _image(ep["tex"], centre, centre, CONC["ancre"], e)       # 0.10a18 : rangée par son centre (passants)
	_courante = avant
	# 0.14a2 : son ombre portée — le hall, pris pour une boîte de 150 pixels de côté et 105 de haut dans son image ;
	# un groupe à elle (elle s'ouvre et se ferme en cours de partie)
	var cote: float = 150.0 * e
	_groupes_portees.append({"noeud": null, "vus": "?", "ombres": [["pied", centre + Vector2(0.0, cote * K), cote, cote, [[-cote, cote, 105.0 * e]], sp]]})
	sp.tree_exiting.connect(demander_ombres)
	demander_ombres()
	if tex != null:
		var v := Sprite2D.new()
		v.texture = tex
		v.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		v.position = sp.offset + CONC["voiture"]
		v.scale = Vector2.ONE * CONC["echelle_voiture"]
		sp.add_child(v)
		var vitre := Polygon2D.new()
		vitre.texture = sp.texture
		var poly := PackedVector2Array()
		for p in ep.get("vitre", VITRE):
			poly.append(p * 640.0 / 1254.0)
		vitre.polygon = poly
		vitre.uv = poly
		vitre.position = sp.offset
		vitre.color = Color(1, 1, 1, 0.42)
		sp.add_child(vitre)
	# couleur de la marque : le calque garde le relief du dessin, la teinte vient de modulate
	var vif := Color(minf(1.6, couleur.r * 1.3), minf(1.6, couleur.g * 1.3), minf(1.6, couleur.b * 1.3))
	var m := Sprite2D.new()
	m.texture = load(ep["marque"])
	m.centered = false
	m.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	m.position = sp.offset
	m.modulate = vif
	sp.add_child(m)
	var en := _Enseigne.new()
	en.texte = nom.to_upper()
	en.police = police_enseigne()
	var place: Dictionary = ep.get("enseigne", ENSEIGNE)
	en.demi_l = place["demi_l"]
	en.demi_h = place["demi_h"]
	if epoque != 1950:                           # caisson clair : les lettres prennent la couleur de la marque, assombrie
		en.encre = couleur.darkened(0.25)
	en.transform = Transform2D(place["dir"], Vector2(0, 1), sp.offset + place["centre"])
	sp.add_child(en)
	# drapeau
	var pied: Vector2 = sp.offset + MAT
	var mat := Polygon2D.new()
	mat.polygon = PackedVector2Array([pied + Vector2(-1.6, 0), pied + Vector2(1.6, 0), pied + Vector2(1.2, -118), pied + Vector2(-1.2, -118)])
	mat.color = Color("3d3a36")
	sp.add_child(mat)
	var drapeau := Polygon2D.new()
	var h := pied + Vector2(1.2, -117)
	drapeau.polygon = PackedVector2Array([h, h + Vector2(30, -5), h + Vector2(62, 2), h + Vector2(58, 34), h + Vector2(30, 29), h + Vector2(0, 36)])
	drapeau.color = vif
	sp.add_child(drapeau)
	var pli := Polygon2D.new()
	pli.polygon = PackedVector2Array([h + Vector2(30, -5), h + Vector2(62, 2), h + Vector2(58, 34), h + Vector2(30, 29)])
	pli.color = Color(0, 0, 0, 0.16)
	sp.add_child(pli)
	return sp


func _poser_campagne(a: Dictionary) -> void:
	var st: String = a["sous_type"]
	if st == "bois":
		for x in range(a["i"], a["i"] + a["l"]):
			for y in range(a["j"], a["j"] + a["h"]):
				_noter("bosquets (arbres provisoires dessinés par le code)")
				var pointe := ecran(axe_u(x + 1), axe_v(y + 1))
				var k: int = 1 + absi((x * 73856093) ^ (y * 19349663)) % 3
				_image("res://assets/campagne/bosquet_%d.png" % k, pointe, pointe, BOSQUET_BAS)
	elif st == "ferme":
		_noter("ferme au carré (planche 6)")
		var t := _monument_taille("ferme_carre", 1.0)
		_monument("ferme_carre", a["i"], a["j"], Vector2(0.5, 0.5) + t / 2, 1.0, (a["i"] + a["j"]) % 2 == 1)


func _poser_voitures() -> void:
	var ordre := range(voies.size())
	for k in range(ordre.size() - 1, 0, -1):
		var j := _rng.randi_range(0, k)
		var t: int = ordre[k]
		ordre[k] = ordre[j]
		ordre[j] = t
	var n := 0
	for k in ordre:
		var v: Dictionary = voies[k]
		if not v["route"] and _rng.randf() < 0.65:
			continue
		var a := noeud(v["a"])
		var b := noeud(v["b"])
		var p := a.lerp(b, _rng.randf_range(0.3, 0.7))
		var selon_u: bool = v["a"].y == v["b"].y
		var cote := (1.0 if _rng.randf() < 0.5 else -1.0) * 0.05
		if selon_u:
			p.y += cote
		else:
			p.x += cote
		var marque := "minerva" if _rng.randf() < 0.55 else "montclair"
		var sp := Sprite2D.new()
		sp.texture = load("res://assets/voitures/%s_%s.png" % [marque, CORPS[_rng.randi_range(0, 4)]])
		if _rng.randf() < 0.22:
			var u := ["camionnette", "fourgonnette", "camion_plateau", "camion_brasserie", "autobus", "camion_laitier",
					"triporteur", "camion_citerne"]
			sp.texture = load("res://assets/vehicules/%s.png" % u[_rng.randi_range(0, u.size() - 1)])
		sp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		sp.scale = Vector2.ONE * VOITURE
		sp.flip_h = selon_u
		sp.position = ecran(p.x, p.y)
		objets.add_child(sp)
		n += 1
		if n >= 46:
			break



# ----------------------------------------------------------------------------- hiérarchie des voies
## Type de voie de chaque ligne de grille, d'après ce qui la borde en ville : beaucoup de routes principales
## → boulevard ; quelques-unes → avenue ; aucune → rue, ou ruelle une fois sur trois ; ligne de côte → promenade.
func _classer_lignes() -> void:
	ligne_cote = -1
	for e in carte["eau"]:
		if e["type"] == "mer":
			var mn := 1e9
			for p in e["trace"]:
				mn = minf(mn, p[0])
			ligne_cote = floori(mn)
	var cu := {}
	var cv := {}
	for v in voies:
		if not bordee(v):
			continue
		var a: Vector2i = v["a"]
		var k: int = a.x if a.x == v["b"].x else a.y
		var dico: Dictionary = cu if a.x == v["b"].x else cv
		var c: Array = dico.get(k, [0, 0])
		c[0 if v["route"] else 1] += 1
		dico[k] = c
	lignes_u = _types(cu, gw, true)
	lignes_v = _types(cv, gh, false)
	var r := _axes(lignes_u)
	_au = r[0]
	_bu = r[1]
	r = _axes(lignes_v)
	_av = r[0]
	_bv = r[1]


func _types(compte: Dictionary, n: int, est_u: bool) -> Array:
	var t := []
	for k in n + 1:
		var c: Array = compte.get(k, [0, 0])
		var typ := "rurale"
		if est_u and k == ligne_cote:
			typ = "promenade"
		elif c[0] >= 8:
			typ = "boulevard"
		elif c[0] >= 4:
			typ = "avenue"
		elif c[0] + c[1] > 0:
			typ = "ruelle" if c[0] == 0 and (k * 7919 + (0 if est_u else 13)) % 10 < 3 else "rue"
		t.append(typ)
	return t


## Vrai si la voie longe au moins une parcelle de ville.
## 0.10a18 : rue qui passe à l'intérieur d'une parcelle de plusieurs cases (sous l'usine Adler, de deux cases sur
## deux) : dessinée sous le bâtiment, mais ni les passants ni les voitures ne l'empruntent.
func interne(v: Dictionary) -> bool:
	var a: Vector2i = v["a"]
	var b: Vector2i = v["b"]
	var c0: Vector2i
	var c1: Vector2i
	if a.x == b.x:
		c0 = Vector2i(a.x - 1, mini(a.y, b.y))
		c1 = Vector2i(a.x, mini(a.y, b.y))
	else:
		c0 = Vector2i(mini(a.x, b.x), a.y - 1)
		c1 = Vector2i(mini(a.x, b.x), a.y)
	var p0: Dictionary = urbain.get(c0, {})
	return not p0.is_empty() and int(p0.get("l", 1)) * int(p0.get("h", 1)) > 1 and p0 == urbain.get(c1, {})


func bordee(v: Dictionary) -> bool:
	var a: Vector2i = v["a"]
	var b: Vector2i = v["b"]
	if a.x == b.x:
		return urbain.has(Vector2i(a.x - 1, mini(a.y, b.y))) or urbain.has(Vector2i(a.x, mini(a.y, b.y)))
	return urbain.has(Vector2i(mini(a.x, b.x), a.y - 1)) or urbain.has(Vector2i(mini(a.x, b.x), a.y))


static func cle_arete(a: Vector2i, b: Vector2i) -> String:
	if b.x < a.x or b.y < a.y:
		var t := a
		a = b
		b = t
	return "%d,%d|%d,%d" % [a.x, a.y, b.x, b.y]


## La case de grille sous un point du plan (Vector2i(-1, -1) hors carte).
func case_du_plan(p: Vector2) -> Vector2i:
	return Vector2i(_au.bsearch(p.x) - 1, _av.bsearch(p.y) - 1)


func _en_mer(p: Vector2) -> bool:
	return ligne_cote >= 0 and p.x > axe_u(ligne_cote) + voie(false, ligne_cote)["ecart"] / 2.0


## Les routes de sortie qui traversent la campagne en ligne droite sont redessinées en courbe : même départ en
## ville, même raccordement au bord de la carte (côté choisi pour ne toucher ni la ville ni la mer).
func _routes_rurales() -> void:
	routes_rurales.clear()
	aretes_remplacees.clear()
	var adj := {}
	for v in voies:
		if not v["route"] or bordee(v):
			continue
		for pair in [[v["a"], v["b"]], [v["b"], v["a"]]]:
			var l: Array = adj.get(pair[0], [])
			l.append(pair[1])
			adj[pair[0]] = l
	for n in adj:
		if not (n.x == 0 or n.y == 0 or n.x == gw or n.y == gh):
			continue
		if n.x == ligne_cote:
			continue
		var chaine := [n]
		var prec := Vector2i(-99, -99)
		var cur: Vector2i = n
		while true:
			var suivant := Vector2i(-99, -99)
			for m in adj.get(cur, []):
				if m != prec and not chaine.has(m):
					suivant = m
			if suivant == Vector2i(-99, -99):
				break
			prec = cur
			cur = suivant
			chaine.append(cur)
		if chaine.size() < 4:
			continue
		var bord := noeud(chaine[0])
		var ville_ := noeud(chaine[-1])
		var choisi := PackedVector2Array()
		for signe in [1.0, -1.0, 0.6, -0.6]:
			var trace := _courbe(ville_, bord, signe * 0.55 * ville_.distance_to(bord))
			if _trace_libre(trace, 0.12):
				choisi = trace
				break
		if choisi.is_empty():
			continue
		choisi.reverse()
		routes_rurales.append(choisi)
		for k in chaine.size() - 1:
			aretes_remplacees[cle_arete(chaine[k], chaine[k + 1])] = true


## Courbe partant droit de la ville puis s'écartant de « ecart » sur le côté en arrivant au bord.
func _courbe(depart: Vector2, arrivee: Vector2, ecart: float) -> PackedVector2Array:
	var d := arrivee - depart
	var n := Vector2(-d.y, d.x).normalized()
	var pts := PackedVector2Array()
	var nb := 40
	for k in nb + 1:
		var s := float(k) / nb
		var lat := ecart * pow(maxf(0.0, (s - 0.18) / 0.82), 1.6) + 0.18 * ecart / maxf(1.0, absf(ecart)) * sin(s * PI * 2.0) * s
		pts.append(depart + d * s + n * lat)
	return pts


func _trace_libre(trace: PackedVector2Array, debut: float) -> bool:
	var total := 0.0
	for k in range(1, trace.size()):
		total += trace[k].distance_to(trace[k - 1])
	var fait := 0.0
	for k in range(1, trace.size()):
		fait += trace[k].distance_to(trace[k - 1])
		if fait < total * debut:
			continue
		var p := trace[k]
		if urbain.has(case_du_plan(p)) or _en_mer(p):
			return false
		if p.x < -0.7 or p.y < -0.7 or p.x > axe_u(gw) + 0.7 or p.y > axe_v(gh) + 0.7:
			return false
	return true


## Voie ferrée : voies de garage dans la cour de la gare, sortie droite du côté libre, puis courbe vers le bord
## de la carte, sans traverser la ville ni les routes redessinées.
func _tracer_rail() -> void:
	rail = PackedVector2Array()
	voies_gare.clear()
	rail_v = -1.0
	var g := {}
	for a in parcelles:
		if a.get("famille", "") == "gare":
			g = a
	if g.is_empty():
		return
	var u0 := bloc_u(g["i"])
	var u1 := fin_u(g["i"], g["l"])
	var v0 := bloc_v(g["j"])
	var v1 := fin_v(g["j"], g["h"])
	var meilleur := []
	var cout_min := 1e9
	for fv in [0.72, 0.28, 0.85, 0.15]:
		var v := lerpf(v0, v1, fv)
		for sens in [-1.0, 1.0]:
			var sortie := Vector2(u0 if sens < 0 else u1, v)
			# sortie droite jusqu'à la première case de campagne, plus un peu
			var p := sortie
			var ok := true
			for k in 40:
				p.x += sens * 0.1
				var c := case_du_plan(p)
				if not urbain.has(c):
					break
				if urbain[c] != g:
					ok = false
					break
			if not ok:
				continue
			var e := p + Vector2(sens * 0.9, 0)
			for cible_v in range(0, gh + 1):
				var f := Vector2(-0.7 if sens < 0 else axe_u(gw) + 0.7, axe_v(cible_v))
				var trace := PackedVector2Array([sortie])
				for k in 31:
					var t := float(k) / 30.0
					var ctrl := e + Vector2(sens * 2.5, 0)
					trace.append(e.lerp(ctrl, t).lerp(ctrl.lerp(f, t), t))
				if not _trace_libre(trace, 0.05):
					continue
				var croise := 0
				for rr in routes_rurales:
					for k in range(0, trace.size() - 1, 2):
						for m in range(0, rr.size() - 1, 2):
							if Geometry2D.segment_intersects_segment(trace[k], trace[k + 1], rr[m], rr[m + 1]) != null:
								croise += 1
				var virage := absf(f.y - v)
				var cout := croise * 50.0 + virage + (0.0 if fv in [0.72, 0.28] else 2.0)
				if cout < cout_min:
					cout_min = cout
					meilleur = [trace, v, sens]
	if meilleur.is_empty():
		return
	rail = meilleur[0]
	rail_v = meilleur[1]
	var dedans := PackedVector2Array([Vector2(u1 if meilleur[2] < 0 else u0, rail_v), rail[0]])
	rail.insert(0, dedans[0])
	for dv in [-0.13, 0.13]:
		var v: float = rail_v + dv
		if v > v0 + 0.05 and v < v1 - 0.05:
			voies_gare.append(PackedVector2Array([Vector2(u0 + 0.12, v), Vector2(u1 - 0.12, v)]))


## Chemins de terre : de chaque ferme à la route la plus proche (droite ou redessinée).
func _chemins_de_ferme() -> void:
	chemins.clear()
	_noeuds_routes.clear()
	for v in voies:
		if not aretes_remplacees.has(cle_arete(v["a"], v["b"])):
			_noeuds_routes[v["a"]] = true
			_noeuds_routes[v["b"]] = true
	for a in campagne:
		if a["sous_type"] != "ferme":
			continue
		var c := Vector2(bloc_u(a["i"]) + 0.5, bloc_v(a["j"]) + 0.5)
		var proche := Vector2.ZERO
		var dmin := 1e9
		for n in _noeuds_routes:
			var p := noeud(n)
			if c.distance_to(p) < dmin:
				dmin = c.distance_to(p)
				proche = p
		for rr in routes_rurales:
			for p in rr:
				if c.distance_to(p) < dmin:
					dmin = c.distance_to(p)
					proche = p
		if dmin < 3.0:
			var milieu := (c + proche) / 2.0 + Vector2(0.18, -0.12)
			chemins.append(PackedVector2Array([c, milieu, proche]))


## Coin de champ légèrement déplacé, pour des parcelles qui ne soient pas des carrés parfaits. Les nœuds qui
## touchent la ville ou une voie droite ne bougent pas.
func coin_champ(i: int, j: int) -> Vector2:
	var p := noeud(Vector2i(i, j))
	var n := Vector2i(i, j)
	if _noeuds_routes.has(n):
		return p
	for d in [Vector2i(0, 0), Vector2i(-1, 0), Vector2i(0, -1), Vector2i(-1, -1)]:
		if urbain.has(n + d):
			return p
	var h := absi((i * 73856093) ^ (j * 19349663))
	return p + Vector2(((h % 1000) / 1000.0 - 0.5) * 0.6, (((h / 1000) % 1000) / 1000.0 - 0.5) * 0.6)


# ----------------------------------------------------------------------------- places, squares, jardins
func _simple(a: Dictionary) -> bool:
	return not a.is_empty() and a.has("famille") and not a["famille"] in ["campagne", "parc", "gare"] \
			and not a.has("lieu") and a["l"] == 1 and a["h"] == 1 and not decors.has(Vector2i(a["i"], a["j"]))


## Quelques îlots restent sans bâtiment : place du marché devant la mairie, squares, jardins ouvriers derrière
## les corons, terrains vagues. Choix reproductible (selon l'identifiant), jamais deux décors voisins.
func _case_mairie() -> Vector2i:
	for a in parcelles:
		if a.get("lieu", "") == "mairie_place":
			return Vector2i(a["i"], a["j"])
	return Vector2i(gw / 2, gh / 2)


func _dist_case(a: Dictionary, m: Vector2i) -> int:
	var d := maxi(absi(a["i"] - m.x), absi(a["j"] - m.y))
	return d if d >= 2 else 99


## 0.18a2 : ville sans mer. Le casino et les grands hôtels font face au parc des villégiatures : jusqu'à quatre îlots de
## villas du côté où leurs façades se voient (au-dessus du parc à l'écran).
var _face_au_parc := {}                # case -> façades vers +v (vrai) ou +u (faux)

func _choisir_hotels() -> void:
	var cand: Array = []
	for a in parcelles:
		if a.get("famille", "") != "parc" or a["quartier"] != "touristique":
			continue
		for y in range(a["j"], a["j"] + a["h"]):
			cand.append([Vector2i(a["i"] - 1, y), false])
		for x in range(a["i"], a["i"] + a["l"]):
			cand.append([Vector2i(x, a["j"] - 1), true])
	for c in cand:
		var b: Dictionary = urbain.get(c[0], {})
		if _face_au_parc.size() < 4 and _simple(b) and b.get("famille", "") == "touristique" and b["l"] * b["h"] == 1:
			_face_au_parc[c[0]] = c[1]
	if not _face_au_parc.is_empty():
		_case_casino = _face_au_parc.keys()[0]


func _choisir_decors() -> void:
	decors.clear()
	# casino : la case du front de mer du milieu
	var cote := []
	for a in parcelles:
		if a.get("famille", "") == "touristique" and a["i"] + a["l"] == ligne_cote:
			cote.append(Vector2i(a["i"], a["j"]))
	cote.sort_custom(func(p, q): return p.y < q.y)
	_case_casino = cote[cote.size() / 2] if not cote.is_empty() else Vector2i(-1, -1)
	_face_au_parc.clear()
	if carte.has("reserve"):
		_choisir_hotels()
	var voisins := [Vector2i(0, 1), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, -1)]
	for a in parcelles:
		if a.get("lieu", "") == "mairie_place":
			var m := Vector2i(a["i"], a["j"])
			for d in voisins:
				var b: Dictionary = urbain.get(m + d, {})
				if _simple(b) and b["quartier"] == "centre":
					decors[m + d] = "place"
					break
	var quotas := {"ouvrier": [3, "jardins"], "residentiel": [2, "square"], "industriel": [2, "terrain_vague"],
			"centre": [1, "eglise"], "touristique": [1, "jardin"]}
	for q in quotas:
		var cand := []
		for a in parcelles:
			if _simple(a) and a["quartier"] == q:
				cand.append(a)
		cand.sort_custom(func(x, y): return _graine(x["id"]) < _graine(y["id"]))
		if q == "centre":
			# l'église au plus près de la mairie, sans toucher la place
			var m := _case_mairie()
			cand.sort_custom(func(x, y): return _dist_case(x, m) < _dist_case(y, m))
		var n := 0
		for a in cand:
			if n >= quotas[q][0]:
				break
			var c := Vector2i(a["i"], a["j"])
			var pres := false
			for d in voisins:
				if decors.has(c + d):
					pres = true
			if pres:
				continue
			decors[c] = quotas[q][1]
			n += 1
	for a in parcelles:
		if a.get("famille", "") == "ouvrier" and a["l"] * a["h"] == 2:
			decors[Vector2i(a["i"], a["j"])] = "jardins"      # jardins derrière le coron (case du fond)


# ----------------------------------------------------------------------------- arbres d'alignement, front de mer
func _alignements() -> void:
	for v in voies:
		if not v["route"]:
			continue
		var a: Vector2i = v["a"]
		var b: Vector2i = v["b"]
		var selon_u := a.y == b.y
		var k := a.y if selon_u else a.x
		var vo := voie(selon_u, k)
		if not vo["type"] in ["boulevard", "avenue"]:
			continue
		var off: float = (vo["chaussee"] / 2.0 + vo["ecart"] / 2.0) / 2.0
		var pas := 0.32 if vo["type"] == "boulevard" else 0.42
		var pa := noeud(a)
		var pb := noeud(b)
		var lon := pa.distance_to(pb)
		var dir := (pb - pa) / lon
		var cotes := []
		if selon_u:
			if urbain.has(Vector2i(mini(a.x, b.x), k - 1)):
				cotes.append(Vector2(0, -off))
			if urbain.has(Vector2i(mini(a.x, b.x), k)):
				cotes.append(Vector2(0, off))
		else:
			if urbain.has(Vector2i(k - 1, mini(a.y, b.y))):
				cotes.append(Vector2(-off, 0))
			if urbain.has(Vector2i(k, mini(a.y, b.y))):
				cotes.append(Vector2(off, 0))
		var marge := 0.36
		var t := marge
		while t < lon - marge + 0.01:
			for c in cotes:
				var h := absi(int((pa.x + t) * 1000) * 31 + int(pa.y * 1000))
				_arbre(pa + dir * t + c, 1 + h % 6, 0.62 if vo["type"] == "boulevard" else 0.55, vo["type"])
			t += pas


## 0.18a2 : une file d'arbres sur les quais, entre la rue et l'eau, sauf devant les ponts.
func _arbres_de_quai() -> void:
	if quais.is_empty():
		return
	var pts: PackedVector2Array = sol.cours(carte["eau"][0]["trace"])
	var j := floori(float(carte["eau"][0]["trace"][0][1]))
	var ponts: Array = []
	for v in voies:
		if v["a"].x == v["b"].x and mini(v["a"].y, v["b"].y) == j:
			ponts.append(axe_u(v["a"].x))
	for q in quais:
		var u: float = bloc_u(q[1]) + 0.1
		while u < fin_u(q[1], q[2] - q[1]) - 0.05:
			var bord: float = sol._v_riviere(pts, u) + q[0] * sol.DEMI_RIVIERE
			var rue: float = axe_v(j) + voie(true, j)["ecart"] / 2.0 if q[0] < 0 else axe_v(j + 1) - voie(true, j + 1)["ecart"] / 2.0
			if absf(bord - rue) > 0.16 and ponts.all(func(p): return absf(p - u) > 0.34):
				_arbre(Vector2(u, lerpf(bord, rue, 0.52)), 1 + absi(int(u * 1000.0)) % 6, 0.55, "avenue")
			u += 0.42


func _front_de_mer() -> void:
	if ligne_cote < 0:
		return
	var vo := voie(false, ligne_cote)
	var x0: float = axe_u(ligne_cote) + vo["decalage"] + vo["chaussee"] / 2.0
	var x1: float = axe_u(ligne_cote) + vo["ecart"] / 2.0
	var r := RandomNumberGenerator.new()
	r.seed = int(carte.get("graine", 0)) + 77
	var couleurs := [Color("f2efe6"), Color("3f6a8a"), Color("b8463c"), Color("e3c25a"), Color("2f5d46")]
	for y in gh:
		var bati := urbain.has(Vector2i(ligne_cote - 1, y))
		var va := bloc_v(y) - TROT
		var vb := bloc_v(y) + 1.0 + TROT
		if bati:
			digues.append(Rect2(x0 + 0.03, va, maxf(x1 - x0 - 0.06, 0.05), vb - va))
		if bati and demo:
			# réverbères sur la digue (en jeu : de vrais réverbères, jeu/mobilier.gd)
			var v := va + 0.2
			while v < vb:
				_volume_plan(Rect2(x1 - 0.06, v, 0.010, 0.010), 0.10, Color("4a4a48"))
				v += 0.55
			# cabines de plage, par rangées colorées
			if urbain[Vector2i(ligne_cote - 1, y)]["quartier"] == "touristique" and r.randf() < 0.8:
				var c: Color = couleurs[r.randi_range(0, couleurs.size() - 1)]
				var w := va + r.randf_range(0.1, 0.3)
				while w < vb - 0.2:
					_volume_plan(Rect2(x1 + 0.12, w, 0.07, 0.06), 0.055, c if int(w * 20) % 2 == 0 else Color("f2efe6"), "u", 0.02, c.darkened(0.2))
					w += 0.085


## Volume posé n'importe où dans le plan (repère du plan, en côtés d'îlot).
func _volume_plan(r: Rect2, hauteur: float, couleur: Color, toit := "plat", hauteur_toit := 0.0, couleur_toit := Color("5d6066")) -> void:
	var v := preload("res://ville/volume.gd").new()
	var sud := ecran(r.end.x, r.end.y)
	v.position = sud
	v.nord = ecran(r.position.x, r.position.y) - sud
	v.est = ecran(r.end.x, r.position.y) - sud
	v.ouest = ecran(r.position.x, r.end.y) - sud
	v.hauteur = hauteur * L
	v.couleur = couleur
	v.toit = toit
	v.hauteur_toit = hauteur_toit * L
	v.couleur_toit = couleur_toit
	objets.add_child(v)

# ----------------------------------------------------------------------------- industrie, gare, campagne (planches 5 et 6)
## Zone industrielle (format 5) : ateliers, entrepôts et dépôts dessinés, une ou deux constructions par case.
func _poser_industrie(a: Dictionary) -> void:
	var st: String = a.get("sous_type", "atelier")
	_noter("zone industrielle : %s (planche 5)" % st)
	for x in range(a["i"], a["i"] + a["l"]):
		for y in range(a["j"], a["j"] + a["h"]):
			var r := RandomNumberGenerator.new()
			r.seed = _graine(a["id"]) + x * 31 + y
			# quatre emplacements par case : devant, à gauche, à droite, au fond (bâtiments à leur vraie taille)
			var choix: Array
			match st:
				"atelier":
					choix = [["usine_emboutissage", 0.8], ["usine_emboutissage", 0.8], ["chaufferie", 0.5], ["chateau_eau_usine", 0.5]]
				"entrepot":
					choix = [["entrepot", 0.6], ["entrepot", 0.6], ["depot", 0.45], ["entrepot", 0.6]]
				_:
					choix = [["depot", 0.6], ["depot", 0.5], ["depot", 0.45], ["depot", 0.5]]
			for k in 4:
				if k == 3 and r.randf() < 0.4:
					continue
				var nom: String = choix[k][0]
				var e: float = choix[k][1]
				var miroir := r.randf() < 0.5
				var t := _monument_taille(nom, e)
				if miroir:
					t = Vector2(t.y, t.x)
				var coin: Vector2 = [Vector2(0.94, 0.94), Vector2(0.06 + t.x, 0.94), Vector2(0.94, 0.06 + t.y),
						Vector2(0.06 + t.x, 0.06 + t.y)][k]
				_monument(nom, x, y, coin, e, miroir)


## Repères de la campagne : fosse de mine et terril près des corons, un moulin, une église de village avec
## son calvaire et son château d'eau, une maison de garde-barrière au passage à niveau.
func _reperes_campagne() -> void:
	var libres: Array = []
	for c in campagne:
		if c["sous_type"] in ["champ", "pre"] and c["l"] == 1 and c["h"] == 1:
			var m := Vector2(bloc_u(c["i"]) + 0.5, bloc_v(c["j"]) + 0.5)
			if _loin_des_traces(m, 0.75):
				libres.append(c)
	if libres.is_empty():
		return
	var pris := {}
	# mine : la case libre la plus proche du quartier ouvrier
	var ouv := _centre_plan("ouvrier")
	var mine := _plus_proche(libres, ouv, pris)
	if not mine.is_empty():
		_noter("fosse de mine et terril (planche 6)")
		case_mine = Vector2i(mine["i"], mine["j"])
		_monument("terril", mine["i"], mine["j"], Vector2(0.50, 0.58), 1.6)
		_monument("chevalement", mine["i"], mine["j"], Vector2(1.0, 1.0), 0.95)
	# village : le plus loin de la ville
	var centre := _centre_plan("centre")
	var village := _plus_loin(libres, centre, pris)
	if not village.is_empty():
		_noter("église de village, calvaire, château d'eau (planche 6)")
		_amenager("pelouse", village["i"], village["j"], Rect2(0.10, 0.10, 0.80, 0.80))
		_amenager("parvis", village["i"], village["j"], Rect2(0.20, 0.70, 0.60, 0.20))
		_amenager("haie", village["i"], village["j"], Rect2(0.10, 0.10, 0.80, 0.025))
		_amenager("haie", village["i"], village["j"], Rect2(0.10, 0.10, 0.025, 0.80))
		_monument("eglise_village", village["i"], village["j"], Vector2(0.70, 0.70), 0.7)
		_monument("calvaire", village["i"], village["j"], Vector2(0.93, 0.95), 0.35)
		_monument("chateau_eau_village", village["i"], village["j"], Vector2(0.25, 0.30), 0.55)
	var moulin := _plus_loin(libres, ouv, pris)
	if not moulin.is_empty():
		_monument("moulin", moulin["i"], moulin["j"], Vector2(0.55, 0.55), 0.6)
	# cimetière : à la lisière, la case libre la plus proche du centre (dessin d'un îlot entier, outils/batiments/cimetiere)
	var cim := _plus_proche(libres, centre, pris)
	if not cim.is_empty():
		case_cimetiere = Vector2i(cim["i"], cim["j"])
		_amenager("pelouse", cim["i"], cim["j"], Rect2(0.02, 0.02, 0.96, 0.96))
		var pointe := ecran(bloc_u(cim["i"]) + 0.95, bloc_v(cim["j"]) + 0.95)
		_image("res://assets/plaques/cimetiere.png", pointe, pointe, CIMETIERE["ancre"], CIMETIERE["echelle"])
	# garde-barrière : là où la voie ferrée coupe une route redessinée, sinon à la sortie de la gare
	for tr in routes_rurales:
		for k in range(1, tr.size()):
			for s in range(1, rail.size()):
				var p = Geometry2D.segment_intersects_segment(tr[k - 1], tr[k], rail[s - 1], rail[s])
				if p != null:
					var cote: Vector2 = (tr[k] - tr[k - 1]).normalized()
					var q: Vector2 = p + Vector2(-cote.y, cote.x) * 0.18 + cote * 0.18
					var cc := case_du_plan(q)
					_monument("garde_barriere", cc.x, cc.y, q - Vector2(bloc_u(cc.x), bloc_v(cc.y)), 0.35)
					return
	for vo in voies:                     # 0.11a5 : ou une rue droite, devant la gare
		var na := noeud(vo["a"])
		var nb := noeud(vo["b"])
		if absf(na.x - nb.x) > 0.01 or aretes_remplacees.has(cle_arete(vo["a"], vo["b"])):
			continue
		for s in range(1, rail.size()):
			var p = Geometry2D.segment_intersects_segment(na, nb, rail[s - 1], rail[s])
			if p != null:
				var q: Vector2 = p + Vector2(-0.52, -0.34)          # dans le pré, côté campagne
				var cc := case_du_plan(q)
				_monument("garde_barriere", cc.x, cc.y, q - Vector2(bloc_u(cc.x), bloc_v(cc.y)), 0.35)
				return


func _centre_plan(q: String) -> Vector2:
	var s := Vector2.ZERO
	var n := 0
	for a in parcelles:
		if a.get("quartier", "") == q and not a.has("usage"):
			s += Vector2(bloc_u(a["i"]), bloc_v(a["j"]))
			n += 1
	return s / maxi(n, 1)


func _plus_proche(cases: Array, p: Vector2, pris: Dictionary) -> Dictionary:
	var best := {}
	var d := INF
	for c in cases:
		var m := Vector2(bloc_u(c["i"]) + 0.5, bloc_v(c["j"]) + 0.5)
		if not pris.has(c["id"]) and m.distance_to(p) < d:
			d = m.distance_to(p)
			best = c
	if not best.is_empty():
		pris[best["id"]] = true
	return best


func _plus_loin(cases: Array, p: Vector2, pris: Dictionary) -> Dictionary:
	var best := {}
	var d := -1.0
	for c in cases:
		var m := Vector2(bloc_u(c["i"]) + 0.5, bloc_v(c["j"]) + 0.5)
		var proche := false
		for autre in pris:
			var o: Dictionary = _case_campagne(autre)
			if not o.is_empty() and absi(o["i"] - c["i"]) + absi(o["j"] - c["j"]) < 4:
				proche = true
		if not pris.has(c["id"]) and not proche and m.distance_to(p) > d:
			d = m.distance_to(p)
			best = c
	if not best.is_empty():
		pris[best["id"]] = true
	return best


func _case_campagne(id: String) -> Dictionary:
	for c in campagne:
		if c["id"] == id:
			return c
	return {}


## Le point est-il à l'écart de la voie ferrée, des routes redessinées et des chemins de ferme ?
func _loin_des_traces(p: Vector2, marge: float) -> bool:
	for tr in routes_rurales + [rail] + chemins:
		for k in range(1, tr.size()):
			var q := Geometry2D.get_closest_point_to_segment(p, tr[k - 1], tr[k])
			if q.distance_to(p) < marge:
				return false
	return true


# ----------------------------------------------------------------------------- grands ensembles en modules (planche 7)
## Un îlot fait environ 28 m (une voiture de 4 m = 0,145 îlot) : les modules sont posés à leur longueur réelle.
## Terrains d'usine : le joueur, puis les concurrents dans l'ordre de la partie.
const USAGES_USINE := ["usine_joueur", "usine_rival", "usine_rival_2"]
const BLOC_M := 27.6


## Échelle d'un dessin pour qu'une de ses faces (1 = gauche, 2 = droite) mesure « metres » au sol.
func _echelle_m(nom: String, metres: float, face := 1) -> float:
	return metres / BLOC_M * L / 2.0 / float(MONUMENTS[nom][face])


## Longueur au sol (en côtés d'îlot) de la face gauche (selon u) d'un dessin à une échelle donnée ; en miroir,
## c'est la face droite du dessin qui longe u.
func _long_u(nom: String, e: float, miroir := false) -> float:
	return float(MONUMENTS[nom][2 if miroir else 1]) * e * 2.0 / L


## Gare de ville : pavillon, aile, corps central, aile, pavillon (≈ 48 m) alignés le long des voies, façade vers la
## rue ; halle aux marchandises de l'autre côté des voies si la place le permet, sinon au fond de la cour.
func _poser_gare(a: Dictionary) -> void:
	_noter("gare de ville en modules (planche 7) et halle aux marchandises")
	var lu := fin_u(a["i"], a["l"]) - bloc_u(a["i"])
	var lv := fin_v(a["j"], a["h"]) - bloc_v(a["j"])
	var rv := rail_v - bloc_v(a["j"])
	var rangee := [["gare_pavillon", 8.0, 2, true], ["gare_aile", 10.0, 1, false], ["gare_centre", 12.0, 1, false],
			["gare_aile", 10.0, 1, false], ["gare_pavillon", 8.0, 2, true]]
	var profondeur := 0.36
	var haut := rv < lv / 2.0          # voies dans la moitié haute de la cour : la gare dessous, côté rue
	var vf := (rv + 0.27 + profondeur) if haut else (rv - 0.27)
	var u := lu - 0.05
	for m in rangee:
		var e := _echelle_m(m[0], m[1], m[2])
		_monument(m[0], a["i"], a["j"], Vector2(u, vf), e, m[3])
		u -= _long_u(m[0], e, m[3])
	var depart := u
	# parvis planté devant la façade
	if haut:
		_amenager("parvis", a["i"], a["j"], Rect2(depart, vf, lu - 0.05 - depart, 0.16))
		for k in 5:
			_arbre(Vector2(bloc_u(a["i"]) + lu - 0.2 - k * 0.38, bloc_v(a["j"]) + vf + 0.22), 1 + k % 6, 0.6)
		var bas := lv - 0.06
		if bas - (vf + 0.32) > 0.2:
			_parking(a["i"], a["j"], Rect2(depart, vf + 0.32, lu - 0.08 - depart, bas - vf - 0.32), false, "centre")
	# halle aux marchandises (miroir : long côté selon u, quai vers +v)
	var em := 0.75
	var tm := _monument_taille("gare_marchandises", em)      # x selon v en miroir
	if haut and rv - 0.27 - tm.x > 0.05:
		_monument("gare_marchandises", a["i"], a["j"], Vector2(lu - 0.15, rv - 0.27), em, true)
	elif not haut and vf - profondeur - 0.1 - tm.x > 0.05:
		_monument("gare_marchandises", a["i"], a["j"], Vector2(lu - 0.15, vf - profondeur - 0.1), em, true)
	else:
		_monument("gare_marchandises", a["i"], a["j"], Vector2(maxf(depart - 0.05, tm.y + 0.05), lv - 0.05), em, true)


## Usine en modules : tête de halle à horloge, travées de halle à sheds (une, deux ou trois selon le stade),
## pignon de brique au bout visible ; devant, bureaux Art déco, puis cheminée, chaufferie, parc de voitures neuves
## et pont roulant aux stades suivants.
func _poser_usine(a: Dictionary) -> void:
	_noter("usines en modules (planche 7) : la halle s'allonge d'une travée par stade")
	var i: int = a["i"]
	var j: int = a["j"]
	var lu := fin_u(i, a["l"]) - bloc_u(i)
	var lv := fin_v(j, a["h"]) - bloc_v(j)
	var et := _echelle_m("halle_travee", 12.0)
	var prof := float(MONUMENTS["halle_travee"][2]) * et * 2.0 / L
	var ep := prof * L / 2.0 / float(MONUMENTS["halle_pignon"][2])      # même profondeur que les travées
	var eh := prof * L / 2.0 / float(MONUMENTS["halle_tete"][2])
	var vf := 0.06 + prof
	var morceaux := []
	var module := func(nom: String, coin: Vector2, e: float) -> Sprite2D:
		var n0 := _ombres_attente.size()
		var sp := _monument(nom, i, j, coin, e)
		_ombre_liee(sp, n0)
		sp.set_meta("module", nom)
		return sp
	# tête de halle à l'entrée (-u), travées, puis pignon de brique qui ferme la halle au bout visible (+u)
	var u := 0.04 + _long_u("halle_tete", eh)
	morceaux.append([module.call("halle_tete", Vector2(u, vf), eh), [1, 2, 3]])
	for n in 3:
		u += _long_u("halle_travee", et)
		var stades := [1, 2, 3].filter(func(s): return s > n)
		morceaux.append([module.call("halle_travee", Vector2(u, vf), et), stades])
		var pignon: Sprite2D = module.call("halle_pignon", Vector2(u + _long_u("halle_pignon", ep), vf), ep)
		morceaux.append([pignon, [n + 1]])
	morceaux.append([module.call("usine_bureaux", Vector2(lu - 0.05, lv - 0.05), 0.65), [1, 2, 3]])
	morceaux.append([module.call("cheminee", Vector2(0.30, vf + 0.16), _echelle_m("cheminee", 7.0)), [2, 3]])
	morceaux.append([module.call("chaufferie", Vector2(0.62, lv - 0.08), 0.55), [3]])
	morceaux.append([module.call("parc_voitures", Vector2(1.55, lv - 0.03), 1.0), [3]])
	morceaux.append([module.call("pont_roulant", Vector2(lu - 0.05, vf + 0.42), 0.55), [3]])
	usines[a["usage"]] = morceaux
	# règles 0.10 : les ateliers qu'on ajoute à l'usine, cachés tant qu'ils ne sont pas bâtis (regler_ateliers) ; la cour
	# n'a de place que pour la cantine, à l'angle de la rue ; les autres se lisent sur l'étiquette de l'usine
	var at := {}
	var pied_c := ecran(bloc_u(i) + 0.30, bloc_v(j) + lv - 0.05)
	at["cantine"] = _image("res://assets/batiments/coron_a4.png", pied_c, pied_c, CORONS["coron_a4"][0], ECHELLE_CORONS * 0.9)
	for k in at:
		at[k].visible = false
	ateliers_usine[a["usage"]] = at
	regler_usine(a["usage"], 1.0, true)


## Règles 0.10 : montre les ateliers bâtis de l'usine.
func regler_ateliers(usage: String, liste: Array) -> void:
	var at: Dictionary = ateliers_usine.get(usage, {})
	for k in at:
		if at[k].visible != liste.has(k):
			demander_ombres()
		at[k].visible = liste.has(k)


## Stade de l'usine selon sa capacité (f = 0,8, 0,9 ou 1 côté carte) ; sans usine, le 1er stade en transparence.
func regler_usine(usage: String, f: float, visible_: bool) -> void:
	var stade := 1 if f < 0.85 else (2 if f < 0.95 else 3)
	if not visible_:
		stade = 1
	for m in usines.get(usage, []):
		var sp: Sprite2D = m[0]
		var montre: bool = stade in m[1]
		var teinte_u := Color(1, 1, 1, 1) if visible_ else Color(1, 1, 1, 0.28)
		if sp.visible != montre or sp.modulate != teinte_u:
			demander_ombres()
		sp.visible = montre
		sp.modulate = teinte_u


## 0.16a2 : les bâtiments d'une usine, ceux de 1950 ou ceux d'après la modernisation. Un module en train de monter
## (jeu/chantiers.gd) attend la fin de son chantier.
func moderniser_usine(usage: String, moderne: bool) -> void:
	for m in usines.get(usage, []):
		var sp: Sprite2D = m[0]
		var nom: String = sp.get_meta("module", "")
		if not USINE_70.has(nom) or sp.get_meta("moderne", false) == moderne or sp.region_enabled:
			continue
		sp.set_meta("moderne", moderne)
		sp.texture = load("res://assets/batiments/%s%s.png" % [nom, "_70" if moderne else ""])
		sp.offset += USINE_70[nom] * (-1.0 if moderne else 1.0)
		if sp.has_meta("offset0_ch"):
			sp.set_meta("offset0_ch", sp.offset)
		if echelles != null:
			echelles._matiere(sp)


# ----------------------------------------------------------------------------- les terrains des autres usines (0.15a5)
## Trois parcelles de deux îlots sur deux, prises à la campagne au bord des rues : l'une près des cités ouvrières, l'autre
## près du centre, la dernière vers la mer. Elles restent des champs tant que personne n'y bâtit.
const TERRAINS_USINE := {"corons": "ouvrier", "mer": "touristique", "terril": "industriel"}


func _choisir_terrains_usine() -> void:
	terrains_usine.clear()
	for cle in TERRAINS_USINE:
		var vise := _centre_plan(TERRAINS_USINE[cle])
		if vise == Vector2.ZERO:
			vise = _centre_plan("centre")
		var best := {}
		var score := INF
		for a in campagne:
			if a["l"] != 2 or a["h"] != 2 or not a["sous_type"] in ["champ", "pre"]:
				continue
			var r := Rect2(bloc_u(a["i"]), bloc_v(a["j"]), fin_u(a["i"], a["l"]) - bloc_u(a["i"]), fin_v(a["j"], a["h"]) - bloc_v(a["j"]))
			var libre := true
			for s in 5:
				for t in 5:
					if libre and not _loin_des_traces(r.position + r.size * Vector2((s + 0.5) / 5.0, (t + 0.5) / 5.0), 0.2):
						libre = false
			if not libre:
				continue
			var d: int = 99
			for n in [Vector2i(a["i"], a["j"]), Vector2i(a["i"] + 2, a["j"]), Vector2i(a["i"], a["j"] + 2), Vector2i(a["i"] + 2, a["j"] + 2)]:
				d = mini(d, int(_rue_proche(n)[1]))
			if d > 1:
				continue
			var sc: float = r.get_center().distance_to(vise) + 1.5 * d
			if sc < score:
				score = sc
				best = a
		if best.is_empty():
			continue
		campagne.erase(best)
		var t: Dictionary = best.duplicate()
		t["usage"] = "usine_site_" + cle
		t["quartier"] = "industriel"
		terrains_usine[cle] = t


## 0.18a2 : dans une ville sans mer, la fête foraine s'installe dans un pré au bord des rues, au plus près du centre et de
## préférence du côté où aucune maison ne la cache. Le pré quitte les champs : ni labours, ni maisons neuves.
func _choisir_champ_de_foire() -> void:
	champ_de_foire.clear()
	if not carte.has("reserve"):
		return
	var centre := _centre_plan("centre")
	var best := {}
	var score := INF
	for a in campagne:
		if not a["sous_type"] in ["champ", "pre"] or mini(a["l"], a["h"]) < 2 and maxi(a["l"], a["h"]) < 4:
			continue
		var r := Rect2(bloc_u(a["i"]), bloc_v(a["j"]), fin_u(a["i"], a["l"]) - bloc_u(a["i"]), fin_v(a["j"], a["h"]) - bloc_v(a["j"]))
		var libre := true
		for s in 6:
			for t in 6:
				if libre and not _loin_des_traces(r.position + r.size * Vector2((s + 0.5) / 6.0, (t + 0.5) / 6.0), 0.2):
					libre = false
		if not libre:
			continue
		var d: int = 99
		for n in [Vector2i(a["i"], a["j"]), Vector2i(a["i"] + a["l"], a["j"]), Vector2i(a["i"], a["j"] + a["h"]), Vector2i(a["i"] + a["l"], a["j"] + a["h"])]:
			d = mini(d, int(_rue_proche(n)[1]))
		if d > 2:
			continue
		var cache := 0
		for x in range(a["i"], a["i"] + a["l"] + 1):
			for y in range(a["j"], a["j"] + a["h"] + 1):
				if (x == a["i"] + a["l"] or y == a["j"] + a["h"]) and urbain.has(Vector2i(x, y)):
					cache += 1
		var sc: float = r.get_center().distance_to(centre) + 1.5 * d + 1.2 * cache
		if sc < score:
			score = sc
			best = a
	if best.is_empty():
		return
	best["sous_type"] = "foire"
	var o := Vector2(bloc_u(best["i"]), bloc_v(best["j"]))
	var t := Vector2(fin_u(best["i"], best["l"]), fin_v(best["j"], best["h"])) - o
	if t.y >= 3.3:                             # trois emplacements en file…
		for k in 3:
			champ_de_foire.append(Rect2(o + Vector2(t.x / 2.0 - 0.5, t.y / 2.0 + (k - 1.5) * 1.1), Vector2(1.0, 1.08)))
	elif t.x >= 3.3:
		for k in 3:
			champ_de_foire.append(Rect2(o + Vector2(t.x / 2.0 + (k - 1.5) * 1.06, t.y / 2.0 - 0.54), Vector2(1.0, 1.08)))
	else:                                      # … ou en équerre dans un pré carré
		var m := o + t / 2.0
		champ_de_foire = [Rect2(m + Vector2(-1.03, -1.10), Vector2(1.0, 1.08)), Rect2(m + Vector2(0.03, -1.10), Vector2(1.0, 1.08)),
				Rect2(m + Vector2(-1.03, 0.02), Vector2(1.0, 1.08))]


## 0.18a2 : les cortèges d'une ville sans mer prennent la rue droite où on les voit le mieux : des façades derrière eux et rien
## de haut devant (une place, un champ, la rivière). Pour chaque sens : [ligne, premier nœud, nombre de rues].
func _choisir_rues_de_fete() -> void:
	rues_de_fete.clear()
	quais.clear()
	if not carte.has("reserve"):
		return
	var rues := {}
	for v in voies:
		if bordee(v):
			rues[cle_arete(v["a"], v["b"])] = true
	var eau: Array = carte["eau"].filter(func(e): return e["type"] != "mer")
	var j := floori(float(eau[0]["trace"][0][1])) if not eau.is_empty() else -1
	for selon_u in [true, false]:
		var best := -1.0
		for k in range(1, (gh if selon_u else gw)):
			if selon_u and j >= 0 and not k in [j, j + 1]:
				continue                         # une ville de rivière défile sur ses quais
			var notes: Array = []
			var n: int = gw if selon_u else gh
			for x in n:
				var a := Vector2i(x, k) if selon_u else Vector2i(k, x)
				var b := a + (Vector2i(1, 0) if selon_u else Vector2i(0, 1))
				if not rues.has(cle_arete(a, b)):
					notes.append(-99.0)
					continue
				var fond := a + (Vector2i(0, -1) if selon_u else Vector2i(-1, 0))
				var devant: Dictionary = urbain.get(a, {})
				var haut: float = 1.0 if devant.is_empty() or devant.get("famille", "") in ["parc", "gare"] or devant.get("usage", "") == "concession" else \
						(0.55 if devant["quartier"] in ["residentiel", "touristique", "bourgeois"] else (0.3 if devant["quartier"] == "ouvrier" else 0.0))
				notes.append(0.7 + haut + (0.4 if urbain.has(fond) else 0.0))
			for d in range(0, n - 5):
				for l in range(6, mini(9, n - d) + 1):
					var s := 0.0
					for x in range(d, d + l):
						s += notes[x]
					if s > best:
						best = s
						rues_de_fete[selon_u] = [k, d, l]
	if j >= 0:                                 # les rives bâties sont maçonnées
		for rive in [-1, 1]:
			var x0 := -1
			for x in gw + 1:
				var bati := urbain.has(Vector2i(x, j - 1 if rive < 0 else j + 1))
				if bati and x0 < 0:
					x0 = x
				elif not bati and x0 >= 0:
					quais.append([rive, x0, x])
					x0 = -1


## Ce qu'on voit d'un terrain : 0 rien (un champ), 1 à 3 le stade de l'usine.
func montrer_terrain(cle: String, stade: int) -> void:
	for m in usines.get("usine_site_" + cle, []):
		var sp: Sprite2D = m[0]
		var montre: bool = stade in m[1]
		if sp.visible != montre:
			demander_ombres()
		sp.visible = montre
		sp.modulate = Color.WHITE


# ----------------------------------------------------------------------------- circuit d'essai (0.10a12)
## Le circuit d'essai prend une grande parcelle de campagne (six îlots, deux sur trois) à la lisière de la ville, au plus
## près de la zone industrielle, à l'écart des routes, du rail et des chemins : la parcelle quitte la campagne (ni
## labours, ni croissance de la ville). Le sol (pelouse, piste, bordures, allée) est dessiné par sol.gd ;
## tribunes, tour de chronométrage, portail, grillage et arbres sont posés ici (_poser_circuit).
func _choisir_circuit() -> void:
	circuit = {}
	var vise := _centre_plan("industriel")
	if vise == Vector2.ZERO:
		vise = _centre_plan("centre")
	var best := {}
	var score := INF
	for a in campagne:
		var n: int = a["l"] * a["h"]
		if not a["sous_type"] in ["champ", "pre"] or n < 4:
			continue
		var r := Rect2(bloc_u(a["i"]), bloc_v(a["j"]), fin_u(a["i"], a["l"]) - bloc_u(a["i"]), fin_v(a["j"], a["h"]) - bloc_v(a["j"]))
		var libre := true
		for s in 6:
			for t in 6:
				if libre and not _loin_des_traces(r.position + r.size * Vector2((s + 0.5) / 6.0, (t + 0.5) / 6.0), 0.3):
					libre = false
		if not libre:
			continue
		var proche := 99
		for c in urbain:
			var dx := maxi(maxi(a["i"] - c.x, c.x - (a["i"] + a["l"] - 1)), 0)
			var dy := maxi(maxi(a["j"] - c.y, c.y - (a["j"] + a["h"] - 1)), 0)
			proche = mini(proche, maxi(dx, dy))
		if proche > 2:
			continue
		var sc: float = r.get_center().distance_to(vise) + (0.0 if n == 6 else (4.0 if n > 6 else 8.0)) + proche \
				+ 0.6 * _rue_proche(Vector2i(a["i"] + a["l"], a["j"] + a["h"]))[1]
		if sc < score:
			score = sc
			best = a
	if best.is_empty():
		return
	campagne.erase(best)
	_geometrie_circuit(best)


## Le nœud de rue de ville (voie bordée par la ville) le plus proche d'un nœud de la grille : [nœud, distance en cases].
func _rue_proche(n: Vector2i) -> Array:
	var best := n
	var d := 999
	for v in voies:
		if not bordee(v):
			continue
		for m in [v["a"], v["b"]]:
			var dd: int = absi(m.x - n.x) + absi(m.y - n.y)
			if dd < d:
				d = dd
				best = m
	return [best, d]


## Tout le tracé dans un repère local : « a » le long de la grande ligne droite (le long du bord du fond le plus long),
## « b » en profondeur depuis ce bord. plan(a, b) le remet dans le repère du plan.
func _geometrie_circuit(p: Dictionary) -> void:
	var r := Rect2(bloc_u(p["i"]), bloc_v(p["j"]), fin_u(p["i"], p["l"]) - bloc_u(p["i"]), fin_v(p["j"], p["h"]) - bloc_v(p["j"]))
	var selon_v: bool = r.size.y >= r.size.x        # grande ligne droite le long de v (bord u = u0, en haut à gauche)
	var A0: float = r.position.y if selon_v else r.position.x
	var A1: float = r.end.y if selon_v else r.end.x
	var B0: float = r.position.x if selon_v else r.position.y
	var B1: float = r.end.x if selon_v else r.end.y
	var plan := func(a: float, b: float) -> Vector2: return Vector2(b, a) if selon_v else Vector2(a, b)
	var e := ECHELLE_CIRCUIT
	var prof_t: float = CIRCUIT["tribune"][1] * e * 2.0 / L       # profondeur d'une tribune (≈ 5 m)
	var long_t: float = CIRCUIT["tribune"][2] * e * 2.0 / L       # longueur (≈ 13 m)
	var prof_c: float = CIRCUIT["tour"][1] * e * 2.0 / L
	var long_c: float = CIRCUIT["tour"][2] * e * 2.0 / L
	var w := PISTE_LARGEUR
	var fond := B0 + 0.06 + maxf(prof_t, prof_c) + 0.10             # bord de la piste côté tribunes
	var m := 0.2
	# ligne médiane de la piste : rectangle aux coins arrondis
	var a0 := A0 + m + w / 2.0
	var a1 := A1 - m - w / 2.0
	var b0 := fond + w / 2.0
	var b1 := B1 - m - w / 2.0
	var rc := minf(0.55, minf(a1 - a0, b1 - b0) * 0.42)
	var pts := PackedVector2Array()
	var courbe := []
	var pas := 0.05
	# départ au milieu de la grande ligne droite, sens des a croissants
	var coins := [[Vector2(a1 - rc, b0 + rc), -PI / 2.0], [Vector2(a1 - rc, b1 - rc), 0.0], [Vector2(a0 + rc, b1 - rc), PI / 2.0],
			[Vector2(a0 + rc, b0 + rc), PI]]
	var mil := (a0 + a1) / 2.0
	var cur := Vector2(mil, b0)
	for k in 4:
		var c: Vector2 = coins[k][0]
		var ang: float = coins[k][1]
		var debut_arc: Vector2 = c + Vector2(cos(ang), sin(ang)) * rc
		var n := maxi(1, int(cur.distance_to(debut_arc) / pas))
		for s in n:
			pts.append(cur.lerp(debut_arc, float(s) / n))
			courbe.append(false)
		var na := maxi(6, int(rc * PI / 2.0 / pas))
		for s in na:
			var t := ang + PI / 2.0 * float(s) / na
			pts.append(c + Vector2(cos(t), sin(t)) * rc)
			courbe.append(true)
		cur = c + Vector2(cos(ang + PI / 2.0), sin(ang + PI / 2.0)) * rc
	var n_fin := maxi(1, int(cur.distance_to(Vector2(mil, b0)) / pas))
	for s in n_fin:
		pts.append(cur.lerp(Vector2(mil, b0), float(s) / n_fin))
		courbe.append(false)
	# tribunes et tour le long de la grande ligne droite, la tour sur la ligne d'arrivée
	var gap := 0.05
	var dispo := (a1 - a0) - 0.3                     # les tribunes peuvent déborder un peu derrière les virages
	var nt := 3
	while nt > 1 and nt * long_t + (nt - 1) * gap + gap * 2.0 + long_c > dispo:
		nt -= 1
	var total := nt * long_t + (nt - 1) * gap + gap * 2.0 + long_c
	var x := mil - total / 2.0
	var poses := []
	for k in nt:
		x += long_t
		poses.append(["tribune", plan.call(x, B0 + 0.06 + prof_t)])
		x += gap
	x += gap + long_c
	poses.append(["tour", plan.call(x, B0 + 0.06 + prof_c)])
	var arrivee := x - long_c / 2.0
	# portail au coin avant, grillage tout autour, à 0,03 du bord
	var fi := 0.03
	var g_l: float = CIRCUIT["portail"][1] * e / L                 # corde du coin coupé par le portail
	var grille := [plan.call(A1 - fi, B1 - fi - g_l), plan.call(A1 - fi, B0 + fi), plan.call(A0 + fi, B0 + fi),
			plan.call(A0 + fi, B1 - fi), plan.call(A1 - fi - g_l, B1 - fi)]
	var porte: Vector2 = plan.call(A1 - fi - g_l / 2.0, B1 - fi - g_l / 2.0)
	# allée : du portail à la piste, et du portail au carrefour
	var vers_piste: Vector2 = plan.call(a1 - rc + rc * 0.62, b1 - rc + rc * 0.62)
	# chemin d'accès : du coin au nœud de la grille, puis le long des axes jusqu'à la rue de ville la plus proche
	var nf := Vector2i(p["i"] + p["l"], p["j"] + p["h"])
	var nr: Vector2i = _rue_proche(nf)[0]
	var acces := PackedVector2Array([porte, plan.call(A1 - fi, B1 - fi), noeud(nf)])
	if nr.x != nf.x and nr.y != nf.y:
		acces.append(noeud(Vector2i(nr.x, nf.y)))
	if nr != nf:
		acces.append(noeud(nr))
	var piste := PackedVector2Array()
	for p_ in pts:
		piste.append(plan.call(p_.x, p_.y))
	var arbres := []
	var y := B0 + 0.55
	while y < B1 - 0.35:
		arbres.append(plan.call(A0 + 0.1, y))
		y += 0.34
	circuit = {"parcelle": p, "rect": r, "selon_v": selon_v, "piste": piste, "courbe": courbe,
			"poses": poses, "arrivee": [plan.call(arrivee, b0), plan.call(arrivee + 0.01, b0) - plan.call(arrivee, b0)],
			"grille": grille, "porte": porte, "allee": [vers_piste, porte], "acces": acces, "arbres": arbres}


func _poser_circuit() -> void:
	if circuit.is_empty():
		return
	_noter("circuit d'essai (planche GPT : tribunes, tour, portail)")
	var p: Dictionary = circuit["parcelle"]
	_courante = p["id"]
	var miroir: bool = not circuit["selon_v"]
	for po in circuit["poses"]:
		var pied: Vector2 = ecran(po[1].x, po[1].y)
		var sp := _image("res://assets/batiments/circuit_%s.png" % po[0], pied, pied, CIRCUIT[po[0]][0], ECHELLE_CIRCUIT, miroir)
		sp.set_meta("interlocuteur", "pilote")
		if po[0] == "tour":
			lieux["pilote"] = sp
	var porte: Vector2 = circuit["porte"]
	var pied_p := ecran(porte.x, porte.y)
	_image("res://assets/batiments/circuit_portail.png", pied_p, pied_p, CIRCUIT["portail"][0], ECHELLE_CIRCUIT).set_meta("interlocuteur", "pilote")
	# grillage : par tronçons courts, pour que chacun se range à sa profondeur
	var G := preload("res://ville/grillage.gd")
	var g: Array = circuit["grille"]
	for k in range(1, g.size()):
		var a: Vector2 = g[k - 1]
		var b: Vector2 = g[k]
		var n := maxi(1, int(ceil(a.distance_to(b) / 0.22)))
		for s in n:
			var t := G.new()
			t.poser(ecran(a.lerp(b, float(s) / n).x, a.lerp(b, float(s) / n).y), ecran(a.lerp(b, float(s + 1) / n).x, a.lerp(b, float(s + 1) / n).y))
			objets.add_child(t)
	var rr := RandomNumberGenerator.new()
	rr.seed = hash(["circuit", p["id"]])
	for q in circuit["arbres"]:
		_arbre(q + Vector2(rr.randf_range(-0.02, 0.02), rr.randf_range(-0.02, 0.02)), rr.randi_range(1, 6), rr.randf_range(0.62, 0.8))
	_courante = ""

