# Le Tour traverse la ville (0.16a3, demande du joueur) : en juillet, tous les trois ou quatre ans, sur un parcours qui
# change à chaque passage. Les rues de la course ferment (les voitures attendent aux barrières ou font le tour), la foule
# prend place sur les trottoirs, puis passent la voiture du directeur de course (une voiture du joueur), les motos,
# l'échappée, le peloton et la voiture-balai. Pur habillage : les comptes n'en savent rien. Le passage va à son terme même
# si le mois change ; on peut le suivre (principal.gd, bandeau « Suivre la course »).
# 0.17a1 : trois autres cortèges empruntent la même mécanique : le rallye d'hiver (1966), la flamme olympique (1968) et le
# défilé des vingt-cinq ans (1975).
extends RefCounted

const Ville = preload("res://ville/ville.gd")
const Pietons = preload("res://jeu/pietons.gd")
const D = preload("res://moteur/D.gd")

const FERMETURE := 11.0              # secondes entre la pose des barrières et le premier véhicule
const VITESSE := 0.40                # côtés d'îlot par seconde
const ZOOM_MINI := 0.16
const ZOOM_FOULE := 0.30             # de plus loin, un spectateur fait quatre pixels et coûte autant à dessiner
const MAILLOTS := 8
## La caravane (planche de GPT) : nom -> [échelle, ce qu'on lit en le touchant]. Deux vues côte à côte, comme les deux-roues.
const CARAVANE := {"podium": [0.54, "Le camion-podium du Tour : musique et réclame"], "bouteille": [0.42, "La caravane publicitaire du Tour"],
		"moto": [0.29, "La moto de reportage : le Tour passera aux actualités"], "suiveuse": [0.41, "Une voiture suiveuse, vélos de rechange sur le toit"],
		"balai": [0.42, "La voiture-balai : elle ramasse ceux qui n'en peuvent plus"]}

## Ce qui distingue les cortèges : [côtés d'îlot par seconde, secondes entre les barrières et le premier passage, où regarder
## derrière la tête].
const GENRES := {"tour": [VITESSE, FERMETURE, 3.0], "rallye": [0.62, 7.0, 2.2], "flamme": [0.26, 6.0, 1.0], "defile": [0.30, 7.0, 1.6]}

var genre := "tour"
var phase := ""                      # "", "barrage", "passage", "fin"
var annee := 0                       # le dernier passage montré
var route: Array = []                # nœuds traversés
var tete := 0.0                      # abscisse du premier véhicule
var passages := 0                    # pour les contrôles
var degagees := 0
var _ville: Ville
var _circulation
var _textures: Dictionary
var _pts := PackedVector2Array()
var _cum := PackedFloat32Array()
var _t := 0.0
var _foule: Array = []               # tronçons de trottoir (_Trottoir)
var _barrieres: Array = []
var _coureurs: Array = []            # {sp, retard, ecart, genre, phase}
var _longueur := 0.0                 # du premier au dernier véhicule
var _fondu := 0.0
var _hop := 0.0
var _degage := 0.0


func _init(ville: Ville, circulation, textures: Dictionary) -> void:
	_ville = ville
	_circulation = circulation
	_textures = textures


## Les années du Tour pour cette partie : tous les trois ou quatre ans, jamais en 1960 (la grande course de la chronique).
static func annees(graine: int) -> Array:
	var out := []
	var a := 1951 + absi(graine) % 3
	var k := 0
	while a <= 1975:
		out.append(a if a != 1960 else 1961)
		a = out[-1] + 3 + absi(hash([graine, "tour", k])) % 2
		k += 1
	return out


## Un parcours d'une dizaine à une vingtaine de rues, sans repasser deux fois au même endroit, qui passe par le centre.
func parcours(graine: int) -> Array:
	var r := RandomNumberGenerator.new()
	r.seed = hash([graine, "parcours"])
	var ouverts := {}
	for cle in _circulation.en_ville:
		var ab: PackedStringArray = String(cle).split("|")
		var a := Vector2i(int(ab[0].get_slice(",", 0)), int(ab[0].get_slice(",", 1)))
		var b := Vector2i(int(ab[1].get_slice(",", 0)), int(ab[1].get_slice(",", 1)))
		if _circulation.a_voie(a, b):
			ouverts[a] = true
			ouverts[b] = true
	var l: Array = ouverts.keys()
	l.sort()
	if l.size() < 8:
		return []
	var centre: Vector2 = Ville.plan(_ville.centre_quartier("centre"))
	var au_centre: Array = l.filter(func(n): return Ville.noeud(n).distance_to(centre) < 1.6)
	if au_centre.is_empty():
		au_centre = l
	var meilleur: Array = []
	for essai in 60:
		var a: Vector2i = l[r.randi_range(0, l.size() - 1)]
		var m: Vector2i = au_centre[r.randi_range(0, au_centre.size() - 1)]
		var b: Vector2i = l[r.randi_range(0, l.size() - 1)]
		if a == m or b == m or a == b:
			continue
		var c1: Array = _circulation.chemin(a, Vector2i(-99, -99), m)
		if c1.size() < 3:
			continue
		var c2: Array = _circulation.chemin(m, c1[-2], b)
		if c2.size() < 3:
			continue
		var tout: Array = c1 + c2.slice(1)
		var vus := {}
		var double := false
		for n in tout:
			double = double or vus.has(n)
			vus[n] = true
		if double or tout.size() > 19:
			continue
		if tout.size() > meilleur.size():
			meilleur = tout
		if tout.size() >= 13:
			break
	return meilleur


## 0.17a1 : la promenade d'un bout à l'autre, où rien ne cache le cortège ; dans un sens ou dans l'autre. À défaut de mer, un
## parcours en ville.
func front_de_mer(graine: int) -> Array:
	var l := []
	if not _ville.rues_de_fete.is_empty():              # 0.18a2 : pas de mer, la plus belle ligne droite de la ville
		var sens: Array = _ville.rues_de_fete.keys()
		for essai in sens.size():
			var selon_u: bool = sens[(absi(graine) + essai) % sens.size()]
			if not _ville.quais.is_empty():             # les quais d'abord : L'Écho dit que le cortège y passe
				selon_u = essai == 0
			var r: Array = _ville.rues_de_fete[selon_u]
			l = []
			for x in range(r[1], r[1] + r[2] + 1):
				var n := Vector2i(x, r[0]) if selon_u else Vector2i(r[0], x)
				if not l.is_empty() and not _circulation.a_voie(l[-1], n):
					break
				l.append(n)
			if l.size() >= 6:
				if absi(graine) % 4 < 2:
					l.reverse()
				return l
		return parcours(graine)
	var suite := []
	for j in range(0, 60):
		var n := Vector2i(_ville.ligne_cote, j)
		if _circulation.a_voie(n, n + Vector2i(0, 1)):
			if suite.is_empty():
				suite.append(n)
			suite.append(n + Vector2i(0, 1))
			if suite.size() > l.size():
				l = suite.duplicate()
		else:
			suite = []
	if l.size() < 6:
		return parcours(graine)
	if genre != "rallye" and l.size() > 8:              # au pas, toute la promenade prendrait un an de jeu : son milieu suffit
		l = l.slice((l.size() - 8) / 2, (l.size() - 8) / 2 + 8)
	if absi(graine) % 2 == 0:
		l.reverse()
	return l


## Milieu de la chaussée à un carrefour : les deux rues peuvent être décalées (promenade).
static func _axe(n: Vector2i) -> Vector2:
	return Ville.noeud(n) + Vector2(float(Ville.voie(false, n.x)["decalage"]), float(Ville.voie(true, n.y)["decalage"]))


func _tracer() -> void:
	_pts = PackedVector2Array([_axe(route[0])])
	for i in range(1, route.size() - 1):
		var c := _axe(route[i])
		var din := (c - _axe(route[i - 1])).normalized()
		var dout := (_axe(route[i + 1]) - c).normalized()
		if din.dot(dout) > 0.99:
			_pts.append(c)
			continue
		var p0 := c - din * 0.13
		var p2 := c + dout * 0.13
		for k in 7:
			var t := k / 6.0
			_pts.append(p0.lerp(c, t).lerp(c.lerp(p2, t), t))
	_pts.append(_axe(route[-1]))
	_cum = PackedFloat32Array([0.0])
	for k in range(1, _pts.size()):
		_cum.append(_cum[k - 1] + _pts[k].distance_to(_pts[k - 1]))


func longueur() -> float:
	return _cum[-1] if not _cum.is_empty() else 0.0


## [point, direction] à l'abscisse s.
func lieu(s: float) -> Array:
	s = clampf(s, 0.0, longueur())
	var k := clampi(_cum.bsearch(s), 1, _pts.size() - 1)
	var l := _cum[k] - _cum[k - 1]
	return [_pts[k - 1].lerp(_pts[k], 0.0 if l <= 0.0 else (s - _cum[k - 1]) / l), (_pts[k] - _pts[k - 1]).normalized()]


func sur_la_course(p: Vector2) -> bool:
	for k in range(1, _pts.size()):
		if Geometry2D.get_closest_point_to_segment(p, _pts[k - 1], _pts[k]).distance_to(p) < 0.10:
			return true
	return false


func actif() -> bool:
	return phase != ""


## Où regarder pour suivre la course : l'échappée, ou le départ tant qu'elle n'est pas là.
func a_suivre() -> Vector2:
	var p: Vector2 = lieu(clampf(tete - float(GENRES[genre][2]), 0.0, longueur()) if phase == "passage" else 0.0)[0]
	return Ville.ecran(p.x, p.y)


## voitures : fabrique d'images données par la carte (« directeur », « moto », « balai ») -> Sprite2D ou null.
func lancer(graine: int, an: int, voitures: Callable, quoi := "tour") -> bool:
	if actif():
		return false
	genre = quoi
	if quoi == "tour":
		annee = an
	route = parcours(hash([graine, an])) if quoi == "tour" else front_de_mer(hash([graine, an, quoi]))
	if route.size() < 6:
		return false
	_tracer()
	_circulation.fermer(route)
	_poser_foule(hash([graine, an, "foule"]))
	match genre:
		"rallye": _poser_rallye(voitures)
		"flamme": _poser_flamme(voitures)
		"defile": _poser_defile(voitures)
		_: _poser_coureurs(voitures)
	phase = "barrage"
	_t = 0.0
	_fondu = 0.0
	tete = 0.0
	degagees = 0
	return true


## Tout s'arrête et s'enlève (retour au menu, film de la ville, partie rechargée).
func arreter() -> void:
	if phase == "":
		return
	phase = ""
	_circulation.fermer([])
	for l in [_foule, _barrieres]:
		for n in l:
			n.queue_free()
		l.clear()
	for c in _coureurs:
		(c["sp"] as Sprite2D).queue_free()
	_coureurs.clear()


func avancer(delta: float, zoom: float) -> void:
	if phase == "":
		return
	var voir := zoom >= ZOOM_MINI
	_t += delta
	_fondu = clampf(_fondu + (-delta if phase == "fin" else delta) / 3.0, 0.0, 1.0)
	for l in [_foule, _barrieres]:
		for n in l:
			n.visible = voir and (zoom >= ZOOM_FOULE or l == _barrieres)
			n.modulate.a = _fondu
	match phase:
		"barrage":
			if _t >= float(GENRES[genre][1]):
				degagees = _circulation.degager(sur_la_course)
				phase = "passage"
				tete = 0.0
		"passage":
			tete += float(GENRES[genre][0]) * delta
			_degage += delta
			if _degage > 0.5:                      # une voiture engagée trop tard se range devant la course
				_degage = 0.0
				degagees += _circulation.degager(sur_la_course)
			_placer(voir, delta)
			if tete - _longueur > longueur():
				phase = "fin"
				passages += 1
				_circulation.fermer([])
		"fin":
			if _fondu <= 0.0:
				arreter()
				return
	# la foule s'anime au passage : on saute, on applaudit
	_hop += delta
	if zoom >= ZOOM_FOULE and phase == "passage" and _hop > 0.10:
		_hop = 0.0
		for f in _foule:
			f.saluer(f.abscisse > tete - _longueur - 0.3 and f.abscisse < tete + 0.9)


func _placer(voir: bool, delta: float) -> void:
	var fin := longueur()
	for c in _coureurs:
		var s: float = tete - float(c["retard"])
		var sp: Sprite2D = c["sp"]
		sp.visible = voir and s > 0.0 and s < fin
		if not sp.visible:
			continue
		var l := lieu(s)
		var d: Vector2 = l[1]
		c["phase"] = float(c["phase"]) + delta
		# chacun ondule un peu dans sa file, et le peloton s'étire dans les virages
		var ecart: float = float(c["ecart"]) + 0.006 * sin(float(c["phase"]) * 1.7)
		var p: Vector2 = l[0] + Vector2(-d.y, d.x) * ecart
		sp.position = Ville.ecran(p.x, p.y)
		sp.modulate.a = clampf(minf(s, fin - s) / 0.35, 0.0, 1.0)
		if c["genre"] == "voiture":
			sp.frame = posmod(int(round(atan2(d.y, d.x) / (TAU / 16.0))), 16)
		elif c["genre"] == "pied":                     # 0.17a1 : un marcheur ou un coureur, huit directions, huit images
			sp.frame = posmod(int(round(atan2(d.y, d.x) / (PI / 4.0))), 8) * 8 + posmod(int(float(c["phase"]) * float(c.get("allure", 9.0))), 8)
			for n in sp.get_children():
				if n is _Calicot:
					n.regler(d)
		else:
			sp.frame = int(c["base"]) + (0 if d.x + d.y > 0.0 else 1)
			sp.flip_h = absf(d.x) > absf(d.y)


func _poser_coureurs(voitures: Callable) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = hash([annee, "coureurs"])
	var tex: Texture2D = load("res://assets/deux_roues/peloton.png")
	var demi := 0.045                                  # demi-largeur roulée ; les ruelles en font 0,045
	var ajouter := func(sp: Sprite2D, retard: float, ecart: float, genre: String, base: int):
		if sp == null:
			return
		sp.visible = false
		_ville.objets.add_child(sp)
		_coureurs.append({"sp": sp, "retard": retard, "ecart": ecart, "genre": genre, "base": base, "phase": r.randf() * TAU})
		_longueur = maxf(_longueur, retard)
	_longueur = 0.0
	ajouter.call(_caravane("podium"), 0.0, 0.0, "velo", 0)
	ajouter.call(_caravane("bouteille"), 0.48, 0.0, "velo", 0)
	ajouter.call(voitures.call("directeur"), 1.15, 0.0, "voiture", 0)
	ajouter.call(voitures.call("moto"), 1.55, -0.028, "moto", 0)
	ajouter.call(voitures.call("moto"), 1.72, 0.030, "moto", 0)
	var coureur := func(maillot: int) -> Sprite2D:
		var sp := Sprite2D.new()
		sp.texture = tex
		sp.hframes = 2 * MAILLOTS
		sp.centered = false
		sp.offset = -Vector2(41.0, 145.6)
		sp.scale = Vector2.ONE * 0.5
		sp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		return sp
	for k in 3:                                        # l'échappée
		var m: int = [1, 3, 5][k]
		ajouter.call(coureur.call(m), 2.35 + 0.10 * k, [0.0, 0.022, -0.02][k], "velo", 2 * m)
	ajouter.call(_caravane("moto"), 2.80, 0.0, "velo", 0)
	ajouter.call(_caravane("suiveuse"), 3.15, 0.0, "velo", 0)
	for k in 42:                                       # le peloton, le maillot jaune bien placé
		var m := 0 if k == 6 else r.randi_range(1, MAILLOTS - 1)
		var rang := k / 4
		ajouter.call(coureur.call(m), 3.95 + 0.075 * rang + r.randf_range(-0.018, 0.018), (float(k % 4) / 1.5 - 1.0) * demi + r.randf_range(-0.006, 0.006), "velo", 2 * m)
	for k in 3:                                        # les attardés
		var m := r.randi_range(1, MAILLOTS - 1)
		ajouter.call(coureur.call(m), 5.75 + 0.16 * k, r.randf_range(-0.03, 0.03), "velo", 2 * m)
	ajouter.call(_caravane("suiveuse"), 5.15, 0.0, "velo", 0)
	ajouter.call(_caravane("balai"), 6.6, 0.0, "velo", 0)


func _ajouter(sp: Sprite2D, retard: float, ecart: float, genre_c: String, plus := {}) -> void:
	if sp == null:
		return
	sp.visible = false
	_ville.objets.add_child(sp)
	var c := {"sp": sp, "retard": retard, "ecart": ecart, "genre": genre_c, "base": 0, "phase": randf() * TAU}
	c.merge(plus, true)
	_coureurs.append(c)
	_longueur = maxf(_longueur, retard)


func _marcheur(nom: String, teinte := Color.WHITE) -> Sprite2D:
	var sp := Sprite2D.new()
	sp.texture = _textures[nom]
	sp.hframes = 8
	sp.vframes = 8
	sp.centered = false
	sp.offset = -Pietons.PIED
	sp.scale = Vector2.ONE * Pietons.ECHELLE
	sp.self_modulate = teinte
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return sp


## 0.17a1 : le rallye d'hiver. Des voitures de toutes les marques, un numéro sur la portière, par groupes serrés puis seules.
func _poser_rallye(voitures: Callable) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = hash([route.size(), "rallye"])
	_longueur = 0.0
	_ajouter(voitures.call("moto"), 0.0, 0.0, "moto")
	var s := 0.9
	for k in 16:
		var sp: Sprite2D = voitures.call("rallye:%d" % k)
		if sp != null:
			var n := _Numero.new()
			n.numero = 3 + (k * 37) % 88
			n.position = Vector2(0, -9.0)
			n.scale = Vector2.ONE / sp.scale
			sp.add_child(n)
		_ajouter(sp, s, r.randf_range(-0.02, 0.02), "voiture")
		s += r.randf_range(0.42, 0.62) if k % 4 != 3 else r.randf_range(1.0, 1.7)
	_ajouter(_caravane("moto"), s, 0.0, "velo")


## 0.17a1 : la flamme olympique. Deux motards, le porteur du flambeau, six coureurs en blanc, une voiture suiveuse.
func _poser_flamme(voitures: Callable) -> void:
	_longueur = 0.0
	_ajouter(voitures.call("moto"), 0.0, -0.028, "moto")
	_ajouter(voitures.call("moto"), 0.05, 0.028, "moto")
	var porteur := _marcheur("homme_brun", Color(1.5, 1.5, 1.55))
	var f := _Flambeau.new()
	f.scale = Vector2.ONE / porteur.scale
	porteur.add_child(f)
	_ajouter(porteur, 0.62, 0.0, "pied", {"allure": 15.0})
	for k in 6:
		_ajouter(_marcheur(["homme_gris", "femme_beige", "homme_brun"][k % 3], Color(1.45, 1.45, 1.5)), 0.80 + 0.11 * (k / 2), 0.022 * (1 if k % 2 == 0 else -1), "pied", {"allure": 14.0})
	_ajouter(_caravane("suiveuse"), 1.55, 0.0, "velo")
	_ajouter(_caravane("moto"), 1.9, 0.0, "velo")


## 0.17a1 : les vingt-cinq ans de l'automobile en ville. Une banderole, une fanfare, puis les voitures sorties des usines de
## la ville depuis 1950, de la plus ancienne à la plus récente.
func _poser_defile(voitures: Callable) -> void:
	_longueur = 0.0
	_ajouter(voitures.call("moto"), 0.0, 0.0, "moto")
	var chef := _marcheur("homme_brun", Color(0.75, 0.85, 1.35))
	var b := _Calicot.new()
	b.texte = "1950 – 1975"
	b.scale = Vector2.ONE / chef.scale
	chef.add_child(b)
	_ajouter(chef, 0.50, 0.0, "pied")
	for k in 12:
		_ajouter(_marcheur(["homme_brun", "homme_gris", "homme_brun"][k % 3], Color(0.72, 0.82, 1.4)), 0.74 + 0.07 * (k / 3), 0.026 * (k % 3 - 1), "pied")
	var s := 1.4
	for k in 26:
		var sp: Sprite2D = voitures.call("defile:%d" % k)
		if sp == null:
			continue
		_ajouter(sp, s, 0.0, "voiture")
		s += 0.34
	_ajouter(voitures.call("moto"), s + 0.1, 0.0, "moto")


static func _caravane(nom: String) -> Sprite2D:
	var sp := Sprite2D.new()
	sp.texture = load("res://assets/vehicules/tour_%s.png" % nom)
	sp.hframes = 2
	sp.centered = false
	var l := sp.texture.get_width() / 2.0
	sp.offset = -Vector2(l / 2.0, sp.texture.get_height() - 3.0 - l * (0.08 if nom == "moto" else 0.15))
	sp.scale = Vector2.ONE * float(CARAVANE[nom][0])
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	sp.set_meta("fiche", CARAVANE[nom][1])
	return sp


## La foule : des tronçons de trottoir, chacun dessiné d'un seul tenant et rangé à sa profondeur parmi les bâtiments.
func _poser_foule(graine: int) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = graine
	var fermes := {}
	for i in range(1, route.size()):
		fermes["%s|%s" % [route[i - 1], route[i]]] = true
		fermes["%s|%s" % [route[i], route[i - 1]]] = true
	var abscisse := 0.0
	for i in range(1, route.size()):
		var a := _axe(route[i - 1])
		var b := _axe(route[i])
		var d := (b - a).normalized()
		var lon := a.distance_to(b)
		var selon_u := absf(d.x) > absf(d.y)
		var chaussee := float(Ville.voie(selon_u, route[i].y if selon_u else route[i].x)["chaussee"])
		var n := Vector2(-d.y, d.x)
		for cote in [-1.0, 1.0]:
			var s := 0.17
			while s < lon - 0.17:
				var e := minf(s + 0.24, lon - 0.17)
				if e - s < 0.05:
					break
				var tr := _Trottoir.new()
				tr.abscisse = abscisse + (s + e) / 2.0
				var mil: Vector2 = a + d * (s + e) / 2.0 + n * cote * (chaussee / 2.0 + 0.030)
				tr.position = Ville.ecran(mil.x, mil.y)
				var regard: Vector2 = -n * cote
				tr.rang = posmod(int(round(atan2(regard.y, regard.x) / (PI / 4.0))), 8)
				# quatre silhouettes au plus par tronçon, pour ne pas multiplier les changements de texture
				var noms := []
				for k in 4:
					noms.append(Pietons.SILHOUETTES[r.randi_range(0, Pietons.SILHOUETTES.size() - 1)])
				var x := s + r.randf_range(0.0, 0.03)
				while x < e:
					if r.randf() < 0.86:
						var p: Vector2 = a + d * x + n * cote * (chaussee / 2.0 + (0.018 if r.randf() < 0.6 else 0.044) + r.randf_range(-0.005, 0.008))
						tr.gens.append([Ville.ecran(p.x, p.y) - tr.position, _textures[noms[r.randi_range(0, 3)]], Pietons.ECHELLE * r.randf_range(0.92, 1.05), r.randf() * TAU, [0, 0, 0, 1, 7][r.randi_range(0, 4)]])
					x += r.randf_range(0.022, 0.050)
				tr.gens.sort_custom(func(g1, g2): return g1[0].y < g2[0].y)
				_ville.objets.add_child(tr)
				_foule.append(tr)
				s = e
		abscisse += lon
	# une barrière en travers de chaque rue qui débouche sur la course
	for nd in route:
		for o in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			if fermes.has("%s|%s" % [nd, nd + o]) or not _circulation.en_ville.has(_circulation._cle(nd, nd + o)):
				continue
			var br := _Barriere.new()
			var selon_u: bool = o.x != 0
			var travers := Vector2(0, 1) if selon_u else Vector2(1, 0)
			var dem := float(Ville.voie(selon_u, nd.y if selon_u else nd.x)["chaussee"]) / 2.0 + 0.012
			var c := _axe(nd) + Vector2(o) * 0.175
			br.position = Ville.ecran(c.x, c.y)
			br.a = Ville.ecran(c.x - travers.x * dem, c.y - travers.y * dem) - br.position
			br.b = Ville.ecran(c.x + travers.x * dem, c.y + travers.y * dem) - br.position
			_ville.objets.add_child(br)
			_barrieres.append(br)


## Un tronçon de trottoir et ses spectateurs. Immobile, il ne se redessine pas.
class _Trottoir extends Node2D:
	var gens: Array = []             # [place, silhouette, échelle, phase]
	var rang := 0                    # direction du regard (rangée de la planche)
	var abscisse := 0.0
	var _saute := false

	func saluer(oui: bool) -> void:
		if oui or _saute:
			_saute = oui
			queue_redraw()

	func _draw() -> void:
		var t := Time.get_ticks_msec() / 1000.0
		for g in gens:
			var haut := 5.0 * maxf(0.0, sin(t * 9.0 + float(g[3]))) if _saute else 0.0
			var tex: Texture2D = g[1]
			var c := tex.get_size() / 8.0
			var e: float = g[2]
			draw_texture_rect_region(tex, Rect2((g[0] as Vector2) - Pietons.PIED * e - Vector2(0, haut), c * e), Rect2(Vector2(0, c.y * posmod(rang + int(g[4]), 8)), c))


## Une barrière de police : une lisse à bandes rouges et blanches sur ses pieds.
class _Barriere extends "res://ville/dessin_fige.gd":
	var a := Vector2.ZERO
	var b := Vector2.ZERO

	func _formes() -> void:
		var h := Vector2(0, -26)
		for p in [a.lerp(b, 0.12), a.lerp(b, 0.5), a.lerp(b, 0.88)]:
			_d_line(p, p + h, Color("5a5148"), 3.0)
		for k in 8:
			_d_line(a.lerp(b, k / 8.0) + h, a.lerp(b, (k + 1) / 8.0) + h, Color("c23a2c") if k % 2 == 0 else Color("efe8da"), 7.0)


## 0.17a1 : le numéro d'une voiture de rallye, sur un disque clair.
class _Numero extends Node2D:
	var numero := 1

	func _draw() -> void:
		draw_circle(Vector2.ZERO, 7.6, Color(0.1, 0.1, 0.1, 0.5))
		draw_circle(Vector2.ZERO, 6.8, Color("f6f1e4"))
		var t := str(numero)
		var police := ThemeDB.fallback_font
		var l := police.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 9).x
		draw_string(police, Vector2(-l / 2.0, 3.2), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("1d1a18"))


## 0.17a1 : le flambeau à bout de bras, et sa flamme qui bat.
class _Flambeau extends Node2D:
	func _process(_d: float) -> void:
		if is_visible_in_tree():
			queue_redraw()

	func _draw() -> void:
		var t := Time.get_ticks_msec() / 1000.0
		var p := Vector2(9, -60)
		draw_line(Vector2(5, -42), p, Color("8c8f94"), 3.0)
		var v := Vector2(sin(t * 7.0) * 2.4, sin(t * 11.0) * 1.8)
		draw_circle(p + Vector2(0, -10), 30.0, Color(1.0, 0.72, 0.25, 0.13))
		draw_circle(p + Vector2(0, -10), 18.0, Color(1.0, 0.72, 0.25, 0.18))
		for f in [[10.5, Color("f08a24")], [7.0, Color("ffc23d")], [3.6, Color("fff3c4")]]:
			var r: float = f[0]
			draw_colored_polygon(PackedVector2Array([p + Vector2(-r * 0.62, -2), p + Vector2(-r * 0.75, -r) + v * 0.3, p + Vector2(0, -r * 2.6) + v, p + Vector2(r * 0.75, -r) + v * 0.3, p + Vector2(r * 0.62, -2)]), f[1])


## 0.17a1 : la banderole du défilé, portée en travers de la rue, lisible de gauche à droite dans tous les sens de marche.
class _Calicot extends Node2D:
	const LARGE := 0.095                 # demi-largeur, en côtés d'îlot
	var texte := ""
	var _e := Vector2.RIGHT

	func regler(d: Vector2) -> void:
		var e := Ville.ecran(-d.y, d.x)
		if e.x < 0.0:
			e = -e
		if e.distance_to(_e) > 0.5:
			_e = e
			queue_redraw()

	func _draw() -> void:
		var g := -_e * LARGE
		var d := _e * LARGE
		for p in [g, d]:
			draw_line(p, p + Vector2(0, -74), Color("5a4632"), 3.0)
		var haut := Vector2(0, -74)
		var bas := Vector2(0, -42)
		draw_colored_polygon(PackedVector2Array([g + haut, d + haut, d + bas, g + bas]), Color("f4ecd8"))
		draw_polyline(PackedVector2Array([g + haut, d + haut, d + bas, g + bas, g + haut]), Color("8c2f2c"), 2.0)
		var police := ThemeDB.fallback_font
		var x := (d - g).normalized()
		var lon := g.distance_to(d)
		var taille := 13
		var l := police.get_string_size(texte, HORIZONTAL_ALIGNMENT_LEFT, -1, taille).x
		var k := minf(1.9, (lon - 8.0) / l)
		draw_set_transform_matrix(Transform2D(x * k, Vector2(0, 1.35), (g + d) / 2.0 + Vector2(0, -50) - x * l * k / 2.0))
		draw_string(police, Vector2.ZERO, texte, HORIZONTAL_ALIGNMENT_LEFT, -1, taille, Color("8c2f2c"))
		draw_set_transform_matrix(Transform2D.IDENTITY)
