# La ville grandit (0.9a9) : d'année en année, des parcelles de campagne qui touchent les quartiers d'habitation
# deviennent des îlots. Chaque îlot passe par un an de chantier (palissade, terre retournée, grue, baraque, bétonnière,
# les maisons qui montent étape par étape, d.après les planches GPT), puis apparaît dans le style du quartier voisin : corons, pavillons,
# immeubles du centre, villas. Le calendrier des chantiers est tiré une fois par partie (graine du monde) :
# quelques chantiers par an dans les années 1950, davantage ensuite. Pure affaire d'image : le moteur n'en sait rien.
extends RefCounted

const Ville = preload("res://ville/ville.gd")
const Sol = preload("res://ville/sol.gd")

const FAMILLES := ["ouvrier", "pavillons", "centre", "bourgeois", "touristique"]
const DE_QUARTIER := {"ouvrier": "ouvrier", "residentiel": "pavillons", "centre": "centre", "bourgeois": "bourgeois", "touristique": "touristique"}
const POIDS := {"pavillons": 1.0, "ouvrier": 0.9, "touristique": 0.6, "centre": 0.5, "bourgeois": 0.4}
const DUREE := 4.0                   # trimestres de chantier
const PREMIERE := 1951
const DERNIERE := 1985              # le plan va au-delà de la fin : la croissance liée aux emplois peut aller plus vite
## Planches de chantier GPT (assets/chantier) : boîte utile de chaque dessin [x min, x max, bas], et celles des
## bâtiments finis qu'elles remplacent pendant le chantier (alignés par le bas et le milieu, à la même largeur).
const BOITES := {
	# 0.10a11 : villas et grand hôtel en chantier, accessoires de voirie (planches GPT, outils/batiments/chantier/gpt_010)
	"villa_1": [3, 516, 321],
	"villa_2": [3, 578, 444],
	"villa_3": [3, 577, 604],
	"hotel_1": [3, 502, 418],
	"hotel_2": [3, 530, 669],
	"hotel_3": [3, 534, 669],
	"voirie_rouleau": [3, 399, 453],
	"voirie_barriere": [3, 355, 317],
	"voirie_paves": [3, 405, 333],
	"voirie_cabane": [3, 387, 433],
	"voirie_betonniere": [3, 340, 371],
	"voirie_brasero": [3, 192, 333],
	"acc_1_1": [3, 359, 391],
	"acc_1_2": [3, 378, 267],
	"acc_1_3": [3, 349, 287],
	"acc_2_1": [3, 323, 287],
	"acc_2_2": [3, 334, 282],
	"acc_2_3": [3, 387, 280],
	"acc_3_1": [3, 371, 302],
	"acc_3_2": [3, 400, 225],
	"acc_3_3": [3, 360, 353],
	"centre_1_1": [3, 220, 351],
	"centre_1_2": [3, 240, 467],
	"centre_1_3": [3, 282, 496],
	"centre_2_1": [3, 330, 487],
	"centre_2_2": [3, 354, 542],
	"centre_2_3": [3, 373, 552],
	"coron_1_1": [3, 237, 227],
	"coron_1_2": [3, 266, 357],
	"coron_1_3": [3, 268, 463],
	"coron_1_4": [3, 255, 444],
	"coron_2_1": [3, 299, 265],
	"coron_2_2": [3, 335, 424],
	"coron_2_3": [3, 348, 565],
	"coron_2_4": [3, 332, 533],
	"coron_3_1": [3, 238, 238],
	"coron_3_2": [3, 268, 382],
	"coron_3_3": [3, 273, 496],
	"coron_3_4": [3, 266, 464],
	"pavillons_1": [0, 695, 658],
	"pavillons_2": [0, 699, 658],
	"pavillons_3": [0, 701, 658],
	"pavillons_4": [1, 702, 658],
	"coron_a1": [1, 256, 326],
	"centre_a1": [2, 241, 415],
	"coron_b1": [0, 275, 339],
	"centre_b1": [2, 231, 380],
	"coron_a2": [0, 334, 397],
	"centre_a2": [2, 243, 444],
	"coron_b2": [1, 353, 400],
	"centre_b2": [2, 239, 447],
	"coron_a3": [1, 271, 341],
	"centre_a3": [2, 267, 450],
	"coron_b3": [1, 300, 360],
	"centre_b3": [2, 242, 457],
	"coron_a4": [0, 328, 393],
	"centre_a4": [2, 267, 441],
	"coron_b4": [1, 364, 402],
	"centre_b4": [2, 269, 445],
	"coron_a5": [0, 290, 372],
	"centre_a5": [2, 261, 439],
	"coron_b5": [0, 304, 367],
	"centre_b5": [2, 258, 437],
	"coron_a6": [1, 326, 412],
	"centre_a6": [2, 300, 468],
	"coron_b6": [1, 335, 414],
	"centre_b6": [2, 290, 457],
	"centre_a7": [2, 295, 479],
	"angle_artdeco": [2, 325, 418],
	"banque": [2, 318, 590],
	"cafe_angle": [2, 311, 659],
	"immeuble_angle": [2, 290, 668],
}
## Accessoires : [dessin, largeur à l'écran en largeurs d'îlot]. Grue : pied du mât à x = 150 px, 388 px de haut.
## 0.10a11 : coin avant de la maçonnerie et largeur des murs de chaque étape (Ancrages.json de GPT) : l'étape se cale
## sur le coin avant et la largeur des façades du dessin fini (ville.gd, MONUMENTS), escaliers et échafaudages à part.
const ANCRES_ETAPES := {
	"villa_1": [Vector2(274.0, 321.0), 513.0],
	"villa_2": [Vector2(310.0, 433.0), 502.0],
	"villa_3": [Vector2(310.0, 593.0), 504.0],
	"hotel_1": [Vector2(265.0, 419.0), 498.0],
	"hotel_2": [Vector2(289.0, 670.0), 478.0],
	"hotel_3": [Vector2(297.0, 669.0), 479.0],
}
const VILLAS := ["villa_maitre", "villa_flamande", "hotel_particulier", "villa_normande", "villa_balneaire", "chalet", "villa_artdeco"]
## Accessoires de voirie posés le long des bords du nouvel îlot (la rue qu'on trace autour) : [image, largeur, place].
const VOIRIE := [["voirie_rouleau", 0.15, Vector2(0.95, 0.42)], ["voirie_barriere", 0.09, Vector2(0.52, 0.96)],
		["voirie_paves", 0.08, Vector2(0.80, 0.95)], ["voirie_brasero", 0.035, Vector2(0.95, 0.78)], ["voirie_cabane", 0.1, Vector2(0.18, 0.93)]]
const GRUE_PIED := Vector2(150.4, 391.0)
const ACCESSOIRES := {"baraque": ["acc_3_1", 0.15], "betonniere": ["acc_2_1", 0.075], "briques": ["acc_3_2", 0.11],
		"brouette": ["acc_1_3", 0.06], "poutrelles": ["acc_2_3", 0.13], "ouvriers": ["acc_3_3", 0.095]}
const PALISSADE := Color("6e5236")
const TERRE_CHANTIER := Color("8d7a5c")

var sites: Array = []                # {cell, fam, t0, etat ("", "chantier", "fini"), noeuds, decor}
var tracteurs                        # jeu/tracteurs.gd : ses champs bâtis sont rayés de sa liste
var chantiers                        # jeu/chantiers.gd : terrains de concession en travaux (sol en terre)
var sol: Node2D                      # chaussées, trottoirs, terre des chantiers : dans le plan de la ville
var _ville: Ville
var _graine := -1
var _tau := -1.0
var _debuts_vus: Array = []          # chantiers déjà lancés : une autre sauvegarde qui les contredit fait tout repartir
var _temps := 0.0
var tau_force := -1.0                # 0.10a6 : le film de la ville (jeu/principal.gd, film_ville) impose sa date


func _init(ville: Ville) -> void:
	_ville = ville
	sol = _Dalles.new()
	sol.hote = self
	sol.transform = ville.sol.transform
	ville.add_child(sol)
	ville.move_child(sol, ville.objets.get_index())


func _famille(a: Dictionary) -> String:
	var f: String = a.get("famille", "")
	if f in FAMILLES:
		return f
	if a.has("usage"):
		return DE_QUARTIER.get(String(a.get("quartier", "")), "")
	return ""


## Le calendrier des chantiers d'une partie : [{cell, fam, t0}], dans l'ordre.
func planifier(graine: int) -> Array:
	var r := RandomNumberGenerator.new()
	r.seed = hash([graine, "croissance"])
	var occ := {}
	for c in _ville.urbain:
		var f := _famille(_ville.urbain[c])
		if f != "":
			occ[c] = f
	var libres := {}
	for a in _ville.campagne:
		# ni bois, ni ferme ; pas les cases isolées (mine, moulin, église, cimetière s'y trouvent)
		if not a["sous_type"] in ["champ", "pre"] or int(a["l"]) * int(a["h"]) < 2:
			continue
		for x in range(a["i"], a["i"] + a["l"]):
			for y in range(a["j"], a["j"] + a["h"]):
				var m := Vector2(Ville.bloc_u(x) + 0.5, Ville.bloc_v(y) + 0.5)
				if _ville._loin_des_traces(m, 0.6):
					libres[Vector2i(x, y)] = true
	var centre := Vector2(_ville._centre_plan("centre"))
	var out := []
	for an in range(PREMIERE, DERNIERE + 1):
		var n := 1 if an <= 1955 else (2 if an <= 1960 else 3)
		for k in n:
			var cands := []
			var total := 0.0
			for c in libres:
				var voisins := {}
				for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					if occ.has(c + d):
						voisins[occ[c + d]] = true
				if voisins.is_empty():
					continue
				var fam := ""
				var meilleur := -1.0
				for f in voisins:
					if float(POIDS[f]) > meilleur:
						meilleur = float(POIDS[f])
						fam = f
				var dist := Vector2(Ville.bloc_u(c.x), Ville.bloc_v(c.y)).distance_to(centre)
				var poids: float = meilleur / (1.0 + dist / 6.0)
				cands.append([c, fam, poids])
				total += poids
			if cands.is_empty():
				return out
			var tire := r.randf() * total
			var choix: Array = cands[-1]
			for x in cands:
				tire -= x[2]
				if tire <= 0.0:
					choix = x
					break
			var t0: int = (an - 1950) * 4 + int(k * 4 / n) + r.randi_range(0, maxi(0, 4 / n - 1))
			out.append({"cell": choix[0], "fam": choix[1], "t0": t0})
			occ[choix[0]] = choix[1]
			libres.erase(choix[0])
	return out


## 0.14a3 : les commerces et services nouveaux de la décennie, et l'année à partir de laquelle un îlot neuf peut en
## recevoir un (assets/batiments/equip_<nom>.png, outils/epoque/batiments.py).
const COMMERCES_NEUFS := [["cine", 1953], ["groupe_scolaire", 1954], ["radio", 1955], ["poste", 1956], ["cafe_tabac", 1957],
		["station_moderne", 1957], ["libre_service", 1958],
		# 0.15a1 : ceux des années 60 et 70
		["supermarche", 1962], ["college", 1963], ["agence_bancaire", 1964], ["station_70", 1965], ["pharmacie", 1966], ["mjc", 1968]]
var _commerces_poses := {}           # nom -> case


func _remettre() -> void:
	for c in _commerces_poses.values():
		_ville.equip_cases.erase(c)
	_commerces_poses.clear()
	for s in sites:
		for n in s.get("noeuds", []):
			if is_instance_valid(n):
				n.queue_free()
		for d in s.get("decor", []):
			if is_instance_valid(d):
				d.queue_free()
	sites.clear()
	_tau = -1.0
	if tracteurs != null:
		tracteurs.exclus.clear()
	sol.queue_redraw()


func avancer(delta: float, zoom: float) -> void:
	_temps += delta
	var w = Jeu.world
	if w == null or not Jeu.fondee():
		if not sites.is_empty() or _graine != -1:
			_graine = -1
			_remettre()
		return
	var tau: float = tau_force if tau_force >= 0.0 else float(w.t) + float(Jeu.mois) / 3.0
	var d: Array = Jeu.chantiers_debuts
	var contredit: bool = d.size() < _debuts_vus.size() or d.slice(0, _debuts_vus.size()) != _debuts_vus
	_debuts_vus = d.duplicate()
	if w.seed != _graine or tau < _tau - 0.01 or contredit:          # autre partie, partie reprise plus tôt
		_remettre()
		_graine = w.seed
		for s in planifier(w.seed):
			s["etat"] = ""
			s["p"] = -1.0
			sites.append(s)
	if tau != _tau:
		_tau = tau
		_mettre_a_jour(tau)


func _mettre_a_jour(tau: float) -> void:
	var change := false
	if Jeu.croissance_emplois:              # débuts décidés trimestre après trimestre par l'emploi (jeu/jeu.gd)
		var d: Array = Jeu.chantiers_debuts
		for k in sites.size():
			sites[k]["t0"] = int(d[k]) if k < d.size() else 1000000
	for s in sites:
		var q: float = (tau - float(s["t0"])) / DUREE
		var etat := "" if q < 0.0 else ("chantier" if q < 1.0 else "fini")
		if etat == "" and s["etat"] == "":
			continue
		if s["etat"] == "" and etat != "":
			_ouvrir(s)
			change = true
		if etat != s["etat"]:
			change = true
			_ville.batis += 1                  # 0.16a1 : antennes et devantures refont leur compte
		s["etat"] = etat
		_montrer(s, clampf(q, 0.0, 1.0))
	if change:
		sol.queue_redraw()


## Pose les dessins de l'îlot (remplacés par leurs étapes, ou rognés, pendant le chantier) et le décor du chantier.
func _ouvrir(s: Dictionary) -> void:
	var c: Vector2i = s["cell"]
	var avant := _ville.objets.get_child_count()
	var a := {"id": "croissance_%d_%d" % [c.x, c.y], "i": c.x, "j": c.y, "l": 1, "h": 1, "famille": s["fam"], "variante": 1}
	_ville._courante = a["id"]
	var pointe := Ville.ecran(Ville.bloc_u(c.x) + 1.0, Ville.bloc_v(c.y) + 1.0)
	# 0.14a3 : ce qu'on bâtit dépend de l'année. À partir de 1952, les îlots du centre reçoivent les immeubles de la
	# Reconstruction ; à partir de 1954, un îlot ouvrier est une cité de logements, plus des corons ; et chaque îlot
	# neuf du centre ou ouvrier amène à son angle le commerce ou le service nouveau de son année, une fois chacun.
	var annee: int = 1950 + int(s["t0"]) / 4
	var neuf: bool = annee >= 1952 and String(s["fam"]) in ["ouvrier", "centre"]
	# 0.15a1 : à partir de 1962, les immeubles des années 60 et 70 (barres, tours, résidences, bureaux)
	_ville.epoque_ilot = ("moderne" if annee >= 1962 else "reconstruction") if neuf else ""
	_ville.equip_cases.erase(c)
	if neuf and (String(s["fam"]) == "centre" or annee >= 1954):
		for e in COMMERCES_NEUFS:
			if int(e[1]) <= annee and not _commerces_poses.has(e[0]):
				_commerces_poses[e[0]] = c
				_ville.equip_cases[c] = e[0]
				break
	s["annee"] = annee
	match String(s["fam"]):
		"ouvrier":
			if annee >= 1954:
				_ville._cite(a, c.x, c.y)
			else:
				_ville._corons(a, c.x, c.y)
		"pavillons":
			_ville._image(Ville.ILOTS["pavillons"]["tex"], pointe, pointe, Ville.ILOTS["pavillons"]["bas"], 1.0, (c.x + c.y) % 2 == 1)
		_:
			_ville._composer(a, c.x, c.y)
	_ville._courante = ""
	_ville.epoque_ilot = ""
	var noeuds := []
	for k in range(avant, _ville.objets.get_child_count()):
		var n: Node = _ville.objets.get_child(k)
		noeuds.append(n)
		if n is Sprite2D and n.texture != null:
			n.set_meta("offset0", n.offset)
			n.set_meta("tex0", n.texture)
			n.set_meta("scale0", n.scale)
			n.set_meta("etapes", etapes_de(n.texture.resource_path.get_file().get_basename()))
	var ombre: MeshInstance2D = _ville.poser_ombres()    # 0.11a3 : les ombres de contact de l'îlot, montrées à la fin du chantier
	if ombre != null:
		ombre.visible = false
		noeuds.append(ombre)
	s["noeuds"] = noeuds
	s["decor"] = []
	if s["fam"] in ["ouvrier", "centre"]:
		var g := _poser(_texture("acc_1_1"), Vector2(c.x + 0.42, c.y + 0.42), 0.0, (c.x + c.y) % 2 == 1)
		g.offset = -GRUE_PIED
		g.scale = Vector2.ONE * (1.0 if s["fam"] == "centre" else 0.85) * Ville.L / 388.0
		s["decor"].append(g)
	if s["fam"] != "pavillons":
		var r := RandomNumberGenerator.new()
		r.seed = hash([c, "accessoires"])
		var places := [Vector2(0.62, 0.30), Vector2(0.32, 0.62), Vector2(0.55, 0.55), Vector2(0.30, 0.34), Vector2(0.66, 0.66), Vector2(0.45, 0.70)]
		var quoi := ["baraque", "betonniere", "briques", "poutrelles", "brouette", "ouvriers"]
		for k in quoi.size():
			var acc: Array = ACCESSOIRES[quoi[k]]
			s["decor"].append(_poser(_texture(acc[0]), Vector2(c.x, c.y) + places[k] + Vector2(r.randf_range(-0.04, 0.04), r.randf_range(-0.04, 0.04)), acc[1], r.randf() < 0.5))
	# la rue qu'on trace autour : rouleau compresseur, barrière, pavés, brasero, cabane de cantonnier
	var rv := RandomNumberGenerator.new()
	rv.seed = hash([c, "voirie"])
	for v in VOIRIE:
		if rv.randf() < 0.8:
			s["decor"].append(_poser(_texture(v[0]), Vector2(c.x, c.y) + v[2] + Vector2(rv.randf_range(-0.03, 0.03), rv.randf_range(-0.02, 0.02)), v[1], rv.randf() < 0.5))
	if tracteurs != null:
		tracteurs.exclus[c] = true


var _textures := {}


func _texture(nom: String) -> Texture2D:
	if not _textures.has(nom):
		_textures[nom] = load("res://assets/chantier/%s.png" % nom)
	return _textures[nom]


## Un accessoire posé au sol (p : case + position dans l'îlot), à « largeur » d'îlot de large, pied au milieu du bas.
func _poser(tex: Texture2D, p: Vector2, largeur: float, miroir: bool) -> Sprite2D:
	var sp := Sprite2D.new()
	sp.texture = tex
	sp.centered = false
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	sp.flip_h = miroir
	var nom := tex.resource_path.get_file().get_basename()
	var bt: Array = BOITES[nom]
	var pied := Vector2((bt[0] + bt[1]) / 2.0, bt[2])
	if miroir:
		pied.x = tex.get_width() - 1.0 - pied.x
	sp.offset = -pied
	if largeur > 0.0:
		sp.scale = Vector2.ONE * largeur * Ville.L / float(bt[1] - bt[0])
	sp.position = Ville.ecran(Ville.bloc_u(int(p.x)) + fposmod(p.x, 1.0), Ville.bloc_v(int(p.y)) + fposmod(p.y, 1.0))
	_ville.objets.add_child(sp)
	return sp


## Les étapes de chantier d'un dessin de bâtiment fini, s'il y en a : corons (4), immeubles du centre (3), îlot de
## pavillons (4, même cadre que le dessin fini).
static func etapes_de(nom: String) -> Array:
	if nom == "pavillons":
		return ["pavillons_1", "pavillons_2", "pavillons_3", "pavillons_4"]
	if nom.begins_with("coron_"):
		var col: int = {"1": 1, "2": 2, "3": 3, "4": 2, "5": 1, "6": 2}.get(nom.right(1), 1)
		return ["coron_%d_1" % col, "coron_%d_2" % col, "coron_%d_3" % col, "coron_%d_4" % col]
	if nom.begins_with("centre_r") or nom.begins_with("centre_m"):
		return []                          # 0.14a3 : les immeubles neufs n'ont pas de planches de chantier, ils montent par le bas
	if nom.begins_with("centre_") or nom in ["angle_artdeco", "banque", "cafe_angle", "immeuble_angle"]:
		var col := 2 if nom.right(1) in ["4", "5", "6", "7"] else 1
		return ["centre_%d_1" % col, "centre_%d_2" % col, "centre_%d_3" % col]
	if nom in VILLAS:
		return ["villa_1", "villa_2", "villa_3"]
	if nom == "grand_hotel":
		return ["hotel_1", "hotel_2", "hotel_3"]
	return []


## Chantier : chaque bâtiment qui a ses planches passe par ses étapes ; les autres montent par le bas après le
## terrassement (premier dixième). Fini : les dessins d'origine reviennent, le décor de chantier s'en va.
func _montrer(s: Dictionary, q: float) -> void:
	var fini: bool = s["etat"] == "fini"
	var monte := 1.0 if fini else clampf((q - 0.12) / 0.8, 0.0, 1.0)
	var cle := -1 if fini else int(q * 48.0)          # un changement par mois au plus
	if s.get("cle", -2) == cle:
		return
	s["cle"] = cle
	for n in s["noeuds"]:
		if not is_instance_valid(n):
			continue
		if not (n is Sprite2D and n.has_meta("tex0")):
			n.visible = fini
			continue
		var etapes: Array = n.get_meta("etapes")
		var tex0: Texture2D = n.get_meta("tex0")
		if fini:
			n.texture = tex0
			n.region_enabled = false
			n.offset = n.get_meta("offset0")
			n.scale = n.get_meta("scale0")
			n.self_modulate = n.get_meta("teinte", Color.WHITE)
			n.visible = true
		elif not etapes.is_empty():
			var k := clampi(int(q * etapes.size()), 0, etapes.size() - 1)
			_etape(n, etapes[k], tex0)
			n.visible = true
		elif tex0.resource_path.contains("/campagne/"):
			n.visible = false                   # les arbres seront plantés à la fin
		else:
			var h: float = tex0.get_height()
			var w: float = tex0.get_width()
			n.visible = monte > 0.02
			n.region_enabled = true
			n.region_rect = Rect2(0, h * (1.0 - monte), w, h * monte)
			n.offset = n.get_meta("offset0") + Vector2(0, h * (1.0 - monte))
			n.self_modulate = Color(0.86, 0.82, 0.76)
	if fini:
		for d in s.get("decor", []):
			if is_instance_valid(d):
				d.queue_free()
		s["decor"] = []


## Met l'étape « nom » à la place du dessin fini : même largeur utile, même milieu du bas (même cadre pour les
## pavillons, dessinés à l'échelle de l'îlot fini).
func _etape(n: Sprite2D, nom: String, tex0: Texture2D) -> void:
	var tex := _texture(nom)
	n.texture = tex
	n.region_enabled = false
	n.self_modulate = n.get_meta("teinte", Color.WHITE)
	if nom.begins_with("pavillons"):
		return
	var nom0 := tex0.resource_path.get_file().get_basename()
	if ANCRES_ETAPES.has(nom) and Ville.MONUMENTS.has(nom0):
		# villas et hôtel : coin avant sur coin avant, largeur des murs sur largeur des façades
		var m0: Array = Ville.MONUMENTS[nom0]
		var a1: Array = ANCRES_ETAPES[nom]
		var s1: Vector2 = n.get_meta("scale0")
		var kk: float = (float(m0[1]) + float(m0[2])) / float(a1[1])
		var q0: Vector2 = m0[0]
		var q1: Vector2 = a1[0]
		if n.flip_h:
			q0.x = tex0.get_width() - 1.0 - q0.x
			q1.x = tex.get_width() - 1.0 - q1.x
		n.scale = s1 * kk
		n.offset = (n.get_meta("offset0") + q0) / kk - q1
		return
	var b0: Array = BOITES[nom0]
	var b1: Array = BOITES[nom]
	var s0: Vector2 = n.get_meta("scale0")
	var k: float = float(b0[1] - b0[0]) / float(b1[1] - b1[0])
	var p0 := Vector2((b0[0] + b0[1]) / 2.0, b0[2])
	var p1 := Vector2((b1[0] + b1[1]) / 2.0, b1[2])
	if n.flip_h:
		p0.x = tex0.get_width() - 1.0 - p0.x
		p1.x = tex.get_width() - 1.0 - p1.x
	n.scale = s0 * k
	n.offset = (n.get_meta("offset0") + p0) / k - p1


func compte(etat: String) -> int:
	return sites.filter(func(s): return s["etat"] == etat).size()


# ----------------------------------------------------------------------------- dessins
## Au sol, dans le plan de la ville : la rue qui fait le tour du nouvel îlot, son trottoir, puis la terre du
## chantier (palissade, ornières, tas de briques) ou le sol de l'îlot fini (jardins, cour, potagers).
class _Dalles extends Node2D:
	var hote

	func _draw() -> void:
		if hote.chantiers != null:
			for c in hote.chantiers.terrains():
				var b0 := Vector2(Ville.bloc_u(c.x), Ville.bloc_v(c.y))
				draw_rect(Rect2(b0, Vector2.ONE), TERRE_CHANTIER)
				for k in 3:
					draw_line(b0 + Vector2(0.08, 0.3 + 0.2 * k), b0 + Vector2(0.92, 0.36 + 0.2 * k), Sol.TERRE.darkened(0.25), 0.018)
				draw_rect(Rect2(b0 + Vector2.ONE * 0.015, Vector2.ONE * 0.97), PALISSADE, false, 0.022)
		var actifs: Array = hote.sites.filter(func(s): return s["etat"] != "")
		var demi := Ville.TROT + Ville.RUE / 2.0
		for s in actifs:
			var b := Vector2(Ville.bloc_u(s["cell"].x), Ville.bloc_v(s["cell"].y))
			draw_rect(Rect2(b - Vector2.ONE * demi, Vector2.ONE * (1.0 + 2.0 * demi)), Sol.CHAUSSEE)
		for s in actifs:
			var b := Vector2(Ville.bloc_u(s["cell"].x), Ville.bloc_v(s["cell"].y))
			draw_rect(Rect2(b - Vector2.ONE * Ville.TROT, Vector2.ONE * (1.0 + 2.0 * Ville.TROT)), Sol.TROTTOIR)
			draw_rect(Rect2(b, Vector2.ONE), Sol.BORDURE, false, 0.012)
		for s in actifs:
			var b := Vector2(Ville.bloc_u(s["cell"].x), Ville.bloc_v(s["cell"].y))
			if s["etat"] == "chantier":
				draw_rect(Rect2(b, Vector2.ONE), TERRE_CHANTIER)
				var h := absi(s["cell"].x * 31 + s["cell"].y * 17)
				for k in 3:                  # ornières des camions
					var y0 := 0.25 + 0.22 * k + 0.03 * (h % 3)
					draw_line(b + Vector2(0.05, y0), b + Vector2(0.95, y0 + 0.08), Sol.TERRE.darkened(0.25), 0.018)
				for k in 3:                  # tas de briques et de sable
					var p := b + Vector2(0.62 + 0.1 * k, 0.12 + 0.05 * ((h + k) % 3))
					draw_rect(Rect2(p, Vector2(0.07, 0.05)), Color("9c5a3c") if k != 1 else Sol.SABLE)
				draw_rect(Rect2(b + Vector2.ONE * 0.015, Vector2.ONE * 0.97), PALISSADE, false, 0.022)
			else:
				match String(s["fam"]):
					"pavillons":
						draw_rect(Rect2(b, Vector2.ONE), Sol.JARDIN_PRIVE)
					"ouvrier":
						draw_rect(Rect2(b, Vector2.ONE), Sol.SOL_ILOT)
						var pg = hote._ville.potagers.get(s["cell"])
						if pg != null:
							draw_rect(Rect2(b + pg[0].position, pg[0].size), Sol.JARDIN_PRIVE)
					"centre":
						draw_rect(Rect2(b, Vector2.ONE), Sol.COUR)
					_:
						draw_rect(Rect2(b, Vector2.ONE), Sol.PELOUSE)
