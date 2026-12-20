# La ville grandit (0.9a9) : d'année en année, des parcelles de campagne qui touchent les quartiers d'habitation
# deviennent des îlots. Chaque îlot passe par un an de chantier (palissade, terre retournée, une grue qui tourne,
# l'immeuble qui monte de mois en mois), puis apparaît dans le style du quartier voisin : corons, pavillons,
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
const DERNIERE := 1975
const ROUILLE := Color("a5502f")
const PALISSADE := Color("6e5236")
const TERRE_CHANTIER := Color("8d7a5c")

var sites: Array = []                # {cell, fam, t0, etat ("", "chantier", "fini"), noeuds, grue, p}
var tracteurs                        # jeu/tracteurs.gd : ses champs bâtis sont rayés de sa liste
var sol: Node2D                      # chaussées, trottoirs, terre des chantiers : dans le plan de la ville
var _ville: Ville
var _graine := -1
var _tau := -1.0
var _temps := 0.0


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


func _remettre() -> void:
	for s in sites:
		for n in s.get("noeuds", []):
			if is_instance_valid(n):
				n.queue_free()
		if s.get("grue") != null and is_instance_valid(s["grue"]):
			s["grue"].queue_free()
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
	var tau: float = float(w.t) + float(Jeu.mois) / 3.0
	if w.seed != _graine or tau < _tau - 0.01:          # autre partie, ou partie reprise plus tôt
		_remettre()
		_graine = w.seed
		for s in planifier(w.seed):
			s["etat"] = ""
			s["p"] = -1.0
			sites.append(s)
	if tau != _tau:
		_tau = tau
		_mettre_a_jour(tau)
	for s in sites:
		if s["etat"] == "chantier" and s["grue"] != null:
			s["grue"].visible = zoom >= 0.1
			s["grue"].avancer(_temps)


func _mettre_a_jour(tau: float) -> void:
	var change := false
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
		s["etat"] = etat
		_montrer(s, clampf(q, 0.0, 1.0))
	if change:
		sol.queue_redraw()


## Pose les dessins de l'îlot (cachés ou rognés pendant le chantier) et la grue.
func _ouvrir(s: Dictionary) -> void:
	var c: Vector2i = s["cell"]
	var avant := _ville.objets.get_child_count()
	var a := {"id": "croissance_%d_%d" % [c.x, c.y], "i": c.x, "j": c.y, "l": 1, "h": 1, "famille": s["fam"], "variante": 1}
	_ville._courante = a["id"]
	var pointe := Ville.ecran(Ville.bloc_u(c.x) + 1.0, Ville.bloc_v(c.y) + 1.0)
	match String(s["fam"]):
		"ouvrier":
			_ville._corons(a, c.x, c.y)
		"pavillons":
			_ville._image(Ville.ILOTS["pavillons"]["tex"], pointe, pointe, Ville.ILOTS["pavillons"]["bas"], 1.0, (c.x + c.y) % 2 == 1)
		_:
			_ville._composer(a, c.x, c.y)
	_ville._courante = ""
	var noeuds := []
	for k in range(avant, _ville.objets.get_child_count()):
		var n: Node = _ville.objets.get_child(k)
		noeuds.append(n)
		if n is Sprite2D:
			n.set_meta("offset0", n.offset)
	s["noeuds"] = noeuds
	var g := _Grue.new()
	g.position = Ville.ecran(Ville.bloc_u(c.x) + 0.45, Ville.bloc_v(c.y) + 0.45)      # au milieu de l'îlot
	g.phase = float(absi(c.x * 73856093 ^ c.y * 19349663) % 628) / 100.0
	g.hauteur = 1.05 if s["fam"] == "centre" else 0.85
	_ville.objets.add_child(g)
	s["grue"] = g
	if tracteurs != null:
		tracteurs.exclus[c] = true


## Chantier : terrassement (premier dixième), puis les bâtiments montent jusqu'aux derniers mois ; fini : tout est là.
func _montrer(s: Dictionary, q: float) -> void:
	var monte := clampf((q - 0.12) / 0.8, 0.0, 1.0)
	if s["etat"] == "fini":
		monte = 1.0
	if absf(monte - float(s["p"])) < 0.001 and s["etat"] != "fini":
		return
	if s["etat"] == "fini" and s.get("acheve", false):
		return
	s["acheve"] = s["etat"] == "fini"
	s["p"] = monte
	for n in s["noeuds"]:
		if not is_instance_valid(n):
			continue
		if n is Sprite2D and n.texture != null:
			var h: float = n.texture.get_height()
			var w: float = n.texture.get_width()
			if monte >= 1.0:
				n.region_enabled = false
				n.offset = n.get_meta("offset0")
				n.visible = true
			else:
				n.visible = monte > 0.02
				n.region_enabled = true
				n.region_rect = Rect2(0, h * (1.0 - monte), w, h * monte)
				n.offset = n.get_meta("offset0") + Vector2(0, h * (1.0 - monte))
			n.self_modulate = Color.WHITE if s["etat"] == "fini" else Color(0.86, 0.82, 0.76)
		else:
			n.visible = s["etat"] == "fini"
	if s["etat"] == "fini" and s["grue"] != null:
		s["grue"].queue_free()
		s["grue"] = null


func compte(etat: String) -> int:
	return sites.filter(func(s): return s["etat"] == etat).size()


# ----------------------------------------------------------------------------- dessins
## Au sol, dans le plan de la ville : la rue qui fait le tour du nouvel îlot, son trottoir, puis la terre du
## chantier (palissade, ornières, tas de briques) ou le sol de l'îlot fini (jardins, cour, potagers).
class _Dalles extends Node2D:
	var hote

	func _draw() -> void:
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


## Grue à tour, dessinée au trait : mât en treillis, flèche qui pivote lentement, contre-flèche et son lest,
## chariot, câble et charge. Coordonnées en pixels de la ville (un îlot fait Ville.L de large).
class _Grue extends Node2D:
	var phase := 0.0
	var hauteur := 0.85               # hauteur du mât, en largeurs d'îlot
	var _angle := 0.0
	var _chariot := 0.6
	var _crochet := 0.5

	func avancer(t: float) -> void:
		_angle = phase + 0.9 * sin(t * 0.11 + phase)
		_chariot = 0.45 + 0.3 * sin(t * 0.17 + phase * 2.0)
		_crochet = 0.35 + 0.25 * sin(t * 0.23 + phase)
		if visible:
			queue_redraw()

	func _draw() -> void:
		var L := Ville.L
		var h := hauteur * L
		var w := 0.04 * L
		var ep := maxf(2.5, 0.0058 * L)
		var c: Color = ROUILLE
		# ombre au sol
		var d := Vector2(cos(_angle), sin(_angle) * Ville.K)
		draw_line(Vector2.ZERO, d * 0.55 * L * 0.5 + Vector2(0.25 * L, 0.06 * L), Color(0, 0, 0, 0.12), w * 0.6)
		# mât
		draw_line(Vector2(-w / 2, 0), Vector2(-w / 2, -h), c, ep)
		draw_line(Vector2(w / 2, 0), Vector2(w / 2, -h), c, ep)
		var y := 0.0
		var gauche := true
		while y > -h + w:
			var y2 := y - w * 1.1
			draw_line(Vector2(-w / 2 if gauche else w / 2, y), Vector2(w / 2 if gauche else -w / 2, y2), c, ep * 0.7)
			gauche = not gauche
			y = y2
		var sommet := Vector2(0, -h)
		var pointe := sommet + Vector2(0, -0.09 * L)
		var bout := sommet + d * 0.58 * L
		var arriere := sommet - d * 0.2 * L
		# flèche en treillis, contre-flèche, haubans
		draw_line(sommet, bout, c, ep * 1.3)
		draw_line(sommet + Vector2(0, -0.025 * L), bout, c, ep)
		draw_line(sommet, arriere, c, ep * 1.3)
		draw_line(pointe, bout, c.darkened(0.2), ep * 0.6)
		draw_line(pointe, arriere, c.darkened(0.2), ep * 0.6)
		draw_line(sommet + Vector2(-w / 2, 0), pointe, c, ep)
		draw_line(sommet + Vector2(w / 2, 0), pointe, c, ep)
		# lest de béton et cabine
		draw_rect(Rect2(arriere + Vector2(-0.03 * L, -0.005 * L), Vector2(0.06 * L, 0.045 * L)), Color("8e8c86"))
		draw_rect(Rect2(sommet + Vector2(w * 0.5, -0.005 * L), Vector2(0.04 * L, 0.035 * L)), Color("d8cfbe"))
		# chariot, câble, crochet et sa charge (une palette de briques)
		var ch := sommet.lerp(bout, _chariot)
		var crochet := ch + Vector2(0, _crochet * h)
		draw_line(ch, crochet, Color("3a3632"), maxf(1.0, ep * 0.4))
		draw_rect(Rect2(ch + Vector2(-0.012 * L, -0.004 * L), Vector2(0.024 * L, 0.012 * L)), c.darkened(0.3))
		draw_rect(Rect2(crochet + Vector2(-0.03 * L, 0.0), Vector2(0.06 * L, 0.03 * L)), Color("9c5a3c"))
