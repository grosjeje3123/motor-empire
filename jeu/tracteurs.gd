# Les travaux des champs (0.9a8) : quelques tracteurs font des allers-retours dans les champs autour de la ville, dans
# le sens des cultures. Au printemps et à l'automne, ils labourent (terre brune et sillons derrière eux) ; l'été, ils
# moissonnent (chaume clair, bottes de paille). L'hiver, ils restent à la ferme et les champs reprennent leur couleur.
# Le travail avance au temps réel (un champ en deux minutes environ), puis le tracteur passe au champ suivant.
# Pur habillage.
extends RefCounted

const Ville = preload("res://ville/ville.gd")
const NB := 6                        # tracteurs en même temps
const PAS := 0.075                   # largeur d'un passage (côtés d'îlot)
const VITESSE := 0.16                # côtés d'îlot par seconde
const ZOOM_MINI := 0.1
const TERRE := Color(0.43, 0.31, 0.22, 0.82)
const SILLON := Color("553b28")
const CHAUME := Color(0.80, 0.72, 0.47, 0.78)
const PAILLE := Color("c9a95a")

var travail := ""                    # "labour", "moisson" ou "" (hiver, ou saisons coupées)
var champs: Array = []               # champs éligibles : {poly, centre, rayon, dir, perp}
var chantiers: Array = []            # un par tracteur : {champ, passes, k, s, fait}
var exclus := {}                     # cases bâties ou en chantier (jeu/croissance.gd) : on n'y laboure plus
var sol: Node2D                      # ce qui est fait, dans le plan de la ville
var engins: Array = []               # les tracteurs, à l'écran
var _ville: Ville
var _t := 0.0
var _redessin := 0.0


func _init(ville: Ville) -> void:
	_ville = ville
	for a in ville.campagne:
		if a.get("sous_type", "") != "champ" or int(a["l"]) * int(a["h"]) < 4:
			continue
		var i: int = a["i"]
		var j: int = a["j"]
		var poly := PackedVector2Array()
		for x in range(i, i + a["l"]):
			poly.append(ville.coin_champ(x, j))
		for y in range(j, j + a["h"]):
			poly.append(ville.coin_champ(i + a["l"], y))
		for x in range(i + a["l"], i, -1):
			poly.append(ville.coin_champ(x, j + a["h"]))
		for y in range(j + a["h"], j, -1):
			poly.append(ville.coin_champ(i, y))
		var hach: int = absi((i * 73856093) ^ (j * 19349663))
		var angle := float(hach % 628) / 100.0          # le sens des cultures, comme sol.gd les peint
		var dir := Vector2(cos(angle), sin(angle))
		var centre := Vector2.ZERO
		for p in poly:
			centre += p
		centre /= poly.size()
		var rayon := 0.0
		for p in poly:
			rayon = maxf(rayon, p.distance_to(centre))
		champs.append({"poly": poly, "centre": centre, "rayon": rayon, "dir": dir, "perp": Vector2(-dir.y, dir.x), "i": i, "j": j, "l": int(a["l"]), "h": int(a["h"])})
	# les champs les plus proches de la ville d'abord : c'est là qu'on les verra
	var milieu := Vector2(Ville.axe_u(ville.gw) / 2.0, Ville.axe_v(ville.gh) / 2.0)
	champs.sort_custom(func(x, y): return x["centre"].distance_to(milieu) < y["centre"].distance_to(milieu))
	sol = _Sol.new()
	sol.transform = ville.sol.transform
	sol.hote = self
	ville.add_child(sol)
	ville.move_child(sol, ville.objets.get_index())
	for k in mini(NB, champs.size()):
		var e := _Tracteur.new()
		e.visible = false
		ville.objets.add_child(e)
		engins.append(e)
		chantiers.append({})


## Les passages d'un champ, en allers-retours : [[début, fin]] dans le plan, découpés par le contour du champ.
func _passes(ch: Dictionary) -> Array:
	var out := []
	var t: float = -ch["rayon"] + PAS / 2.0
	var aller := true
	while t < ch["rayon"]:
		var ligne := PackedVector2Array([ch["centre"] + ch["perp"] * t - ch["dir"] * ch["rayon"], ch["centre"] + ch["perp"] * t + ch["dir"] * ch["rayon"]])
		for m in Geometry2D.clip_polyline_with_polygon(ligne, ch["poly"]):
			if m.size() >= 2 and m[0].distance_to(m[m.size() - 1]) > 0.08:
				out.append([m[0], m[m.size() - 1]] if aller else [m[m.size() - 1], m[0]])
		aller = not aller
		t += PAS
	return out


func _nouveau_chantier(k: int) -> void:
	# le champ suivant pour ce tracteur : on fait tourner la liste, sans prendre un champ déjà occupé
	var pris := chantiers.map(func(c): return c.get("champ", -1))
	var depart: int = (chantiers[k].get("champ", k - NB) + NB) % maxi(1, champs.size())
	for d in champs.size():
		var n := (depart + d) % champs.size()
		if not pris.has(n) and not _entame(champs[n]):
			chantiers[k] = {"champ": n, "passes": _passes(champs[n]), "k": 0, "s": 0.0, "fait": []}
			return
	chantiers[k] = {}


## Un champ dont la ville a pris une case (chantier ou îlot) n'est plus labouré.
func _entame(ch: Dictionary) -> bool:
	for x in range(ch["i"], ch["i"] + ch["l"]):
		for y in range(ch["j"], ch["j"] + ch["h"]):
			if exclus.has(Vector2i(x, y)):
				return true
	return false


## Saison montrée : "printemps" et "automne" labourent, "ete" moissonne, le reste arrête les travaux.
func regler(saison: String) -> void:
	var t := "labour" if saison in ["printemps", "automne"] else ("moisson" if saison == "ete" else "")
	if t == travail:
		return
	travail = t
	for k in chantiers.size():
		chantiers[k] = {}
		if travail != "":
			chantiers[k]["champ"] = k - NB
			_nouveau_chantier(k)
			# chaque tracteur commence à un endroit différent de son champ
			var c: Dictionary = chantiers[k]
			if not c.is_empty():
				c["k"] = int(c["passes"].size() * (0.15 + 0.6 * float(k) / NB))
				for p in c["k"]:
					c["fait"].append(c["passes"][p])
	for e in engins:
		e.visible = false
		e.moisson = travail == "moisson"
	sol.redessiner()


func avancer(delta: float, zoom: float) -> void:
	if travail == "":
		return
	_t += delta
	var voir := zoom >= ZOOM_MINI
	for k in chantiers.size():
		var c: Dictionary = chantiers[k]
		if c.is_empty() or c["passes"].is_empty():
			continue
		var p: Array = c["passes"][c["k"]]
		var longueur: float = p[0].distance_to(p[1])
		c["s"] += VITESSE * delta
		if c["s"] >= longueur:
			c["fait"].append(p)
			c["s"] = 0.0
			c["k"] += 1
			if c["k"] >= c["passes"].size():
				_nouveau_chantier(k)
				c = chantiers[k]
			sol.champ_fini(k)
			if c.is_empty() or c["passes"].is_empty():
				continue
			p = c["passes"][c["k"]]
			longueur = p[0].distance_to(p[1])
		var pos: Vector2 = p[0].lerp(p[1], clampf(c["s"] / maxf(longueur, 0.001), 0.0, 1.0))
		var e = engins[k]
		e.visible = voir
		e.position = Ville.ecran(pos.x, pos.y)
		var sens := Ville.ecran(p[1].x, p[1].y) - Ville.ecran(p[0].x, p[0].y)
		e.vers_gauche = sens.x < 0
		e.t = _t + k
		e.queue_redraw()
	_redessin += delta
	if _redessin > 0.25:                 # la bande en cours s'allonge derrière le tracteur
		_redessin = 0.0
		sol.queue_redraw()


## Ce qui est fait, dessiné dans le plan de la ville : bandes de terre (ou de chaume) et bottes de paille.
class _Sol extends Node2D:
	## 0.10a18 : les bandes finies de chaque champ vont dans un maillage, un par chantier (refait seulement quand une
	## de ses bandes se termine) ; seule la bande en cours, derrière chaque tracteur, est redessinée tous les quarts de
	## seconde. Avant, tous les champs (et chaque botte de paille) étaient redessinés forme par forme : plus de mille
	## appels de dessin en été.
	var hote
	var _champs := {}                  # chantier -> _Champ

	func redessiner() -> void:
		for k in _champs:
			_champs[k].redessiner()
		if hote != null:
			for k in hote.chantiers.size():
				champ_fini(k)
		queue_redraw()

	func champ_fini(k: int) -> void:
		if not _champs.has(k):
			var ch := _Champ.new()
			ch.hote = hote
			ch.k = k
			add_child(ch)
			_champs[k] = ch
		_champs[k].redessiner()

	func _draw() -> void:
		if hote == null or hote.travail == "":
			return
		var moisson: bool = hote.travail == "moisson"
		for c in hote.chantiers:
			if c.is_empty() or c["passes"].is_empty() or c["k"] >= c["passes"].size():
				continue
			var p: Array = c["passes"][c["k"]]
			var l: float = p[0].distance_to(p[1])
			var b: Vector2 = p[0].lerp(p[1], clampf(c["s"] / maxf(l, 0.001), 0.0, 1.0))
			draw_line(p[0], b, CHAUME if moisson else TERRE, PAS + 0.006)
			if not moisson:
				draw_line(p[0], b, SILLON, 0.012)


class _Champ extends "res://ville/dessin_fige.gd":
	var hote
	var k := 0

	func _formes() -> void:
		if hote == null or hote.travail == "" or k >= hote.chantiers.size():
			return
		var c: Dictionary = hote.chantiers[k]
		if c.is_empty():
			return
		var moisson: bool = hote.travail == "moisson"
		var morceaux: Array = c["fait"]
		for n in morceaux.size():
			var m: Array = morceaux[n]
			_d_line(m[0], m[1], CHAUME if moisson else TERRE, PAS + 0.006)       # les bouts sont déjà au bord du champ
			if not moisson:
				_d_line(m[0], m[1], SILLON, 0.012)
			elif n % 3 == 1:
				var l2: float = m[0].distance_to(m[1])
				var s := 0.18
				while s < l2 - 0.05:
					var q: Vector2 = m[0].lerp(m[1], s / l2)
					_d_circle(q, 0.022, PAILLE)
					_d_arc(q, 0.022, 0.0, TAU, 8, Color(0.55, 0.43, 0.2, 0.8), 0.006)
					s += 0.32


## Un tracteur des années 50, de profil (à l'écran), avec sa charrue ou sa moissonneuse-lieuse.
class _Tracteur extends Node2D:
	var vers_gauche := false
	var moisson := false
	var t := 0.0

	func _draw() -> void:
		var s := -1.0 if vers_gauche else 1.0
		var rouge := Color("b8452e")
		var noir := Color("2a2622")
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(s, 1.0) * 2.3)
		draw_colored_polygon(PackedVector2Array([Vector2(-14, 1), Vector2(16, 1), Vector2(16, 5), Vector2(-14, 5)]), Color(0, 0, 0, 0.15))
		# l'outil tiré derrière : charrue (socs) ou moissonneuse (cadre jaune et rabatteur)
		if moisson:
			draw_rect(Rect2(-34, -10, 18, 9), Color("d8b23a"))
			draw_circle(Vector2(-25, -12), 5.0, Color(0.55, 0.43, 0.2, 0.9))
			draw_line(Vector2(-16, -5), Vector2(-10, -5), noir, 1.5)
		else:
			draw_line(Vector2(-11, -4), Vector2(-26, -2), noir, 1.6)
			for k in 3:
				draw_line(Vector2(-16 - k * 4, -2), Vector2(-19 - k * 4, 2), Color("8a9095"), 2.0)
		draw_rect(Rect2(-6, -14, 17, 9), rouge)                         # capot
		draw_rect(Rect2(-9, -21, 7, 12), rouge.darkened(0.15))          # poste de conduite
		draw_circle(Vector2(-5, -25), 3.2, Color("d2a27f"))             # le conducteur
		draw_arc(Vector2(-5, -26), 3.4, PI, TAU, 8, Color("3e5a7a"), 2.0)
		draw_line(Vector2(8, -14), Vector2(8, -21), noir, 1.5)          # pot d'échappement
		var bouffee := fposmod(t * 1.5, 1.0)
		draw_circle(Vector2(8 + bouffee * 4, -23 - bouffee * 8), 2.0 + 2.5 * bouffee, Color(0.35, 0.33, 0.3, 0.45 * (1.0 - bouffee)))
		draw_circle(Vector2(-6, -4), 7.5, noir)                          # grande roue arrière
		draw_circle(Vector2(-6, -4), 3.2, rouge)
		draw_circle(Vector2(10, -2), 4.0, noir)                          # petite roue avant
		draw_circle(Vector2(10, -2), 1.6, rouge)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
