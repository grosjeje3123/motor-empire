# Les décors de la chronique (0.9a6) : ce que l'événement de l'année montre en ville.
#   « pavoise » (été 1950)  : guirlandes de fanions tricolores en travers des rues du centre et de la promenade ;
#   « greve »   (été 1953)  : un piquet devant chaque usine en service, avec sa banderole ;
#   « course »  (été 1960)  : fanions de fête sur la promenade, spectateurs le long de la chaussée, et le peloton
#                             qui passe sur le front de mer.
# Les autres décors (meeting aérien, grand froid, plage bondée, rues vides) sont chez large.gd, saisons.gd, meteo.gd,
# plage.gd et carte.gd. Tout est posé une fois, à la première demande ; rien n'est tiré au hasard à l'exécution.
extends RefCounted

const Ville = preload("res://ville/ville.gd")
const Pietons = preload("res://jeu/pietons.gd")
const ZOOM_MINI := 0.16
const TRICOLORE := [Color("2f4f8f"), Color("f1ece0"), Color("b8322a")]
const FETE := [Color("e2b23a"), Color("f1ece0"), Color("b8322a"), Color("3d8f6a"), Color("2f6fa8")]

var actifs := {}                     # décor -> montré ?
var groupes := {}                    # décor -> [nœuds à montrer ensemble]
var guirlandes := 0
var piquets := 0
var spectateurs := 0
var peloton: Node2D
var _ville: Ville
var _rues: Dictionary
var _textures: Dictionary
var _fondus := {}
var _usines := {}                    # usage -> groupe du piquet
var fetes                            # jeu/fetes.gd (0.17a1) : la fête foraine, la rue piétonne
var pietons                          # donnés par la carte
var circulation
var usines_en_greve: Array = []      # usages d'usine en service (donnés par la carte)


func _init(ville: Ville, rues: Dictionary, textures: Dictionary) -> void:
	_ville = ville
	_rues = rues
	_textures = textures
	fetes = load("res://jeu/fetes.gd").new(ville, rues, textures)


func _poser_foraine() -> void:
	groupes["foraine"] = fetes.foraine(_groupe)


func _poser_pietonne() -> void:
	groupes["pietonne"] = fetes.pietonne(_groupe, circulation) if circulation != null else []


## Montre les décors demandés, retire les autres, en fondu.
func regler(decors: Array, hote: Node) -> void:
	for d in ["pavoise", "greve", "course", "foraine", "pietonne"]:
		var oui: bool = decors.has(d) or (d == "pavoise" and (decors.has("flamme") or decors.has("defile")))      # 0.17a1
		if oui == actifs.get(d, false):
			continue
		actifs[d] = oui
		if oui and not groupes.has(d):
			call("_poser_" + d)
		if d == "foraine" and pietons != null:
			pietons.eviter(fetes.obstacles if oui else [])          # les flâneurs contournent les baraques
		if d == "pietonne" and circulation != null and not fetes.rue_pietonne.is_empty():
			circulation.interdire(fetes.rue_pietonne if oui else [])
		if d == "greve":
			for usage in _usines:
				_usines[usage].set_meta("en_service", usines_en_greve.has(usage))
		if _fondus.has(d) and _fondus[d].is_valid():
			_fondus[d].kill()
		var f := hote.create_tween()
		f.set_parallel(true)
		_fondus[d] = f
		for n in groupes[d]:
			if oui:
				n.visible = n.get_meta("en_service", true)
			f.tween_property(n, "modulate:a", 1.0 if oui else 0.0, 4.0)
		if not oui:
			var l: Array = groupes[d]
			f.chain().tween_callback(func():
				for n in l:
					n.visible = false)


## Le peloton roule ; de loin, tout ce petit monde est masqué (trop petit pour être vu).
func avancer(delta: float, zoom: float) -> void:
	var voir := zoom >= ZOOM_MINI
	for d in groupes:
		for n in groupes[d]:
			if n.has_meta("detail"):
				n.set_meta("voir", voir)
			if n is _Groupe:
				n.regler_vue(voir)             # 0.11a4 : guirlandes comprises
	if peloton != null and peloton.visible:
		peloton.avancer(delta, voir)
	if fetes != null:
		fetes.avancer(delta, voir)


# ----------------------------------------------------------------------------- pose
func _groupe() -> Node2D:
	var g := _Groupe.new()
	g.y_sort_enabled = true          # ses enfants se rangent parmi les objets de la ville, chacun à sa profondeur
	g.visible = false
	g.modulate = Color(1, 1, 1, 0)
	_ville.objets.add_child(g)
	return g


func _guirlande(g: Node2D, p1: Vector2, p2: Vector2, teintes: Array, poteaux: bool, decale: int) -> void:
	var n := _Guirlande.new()
	var e1 := Ville.ecran(p1.x, p1.y)
	var e2 := Ville.ecran(p2.x, p2.y)
	n.position = (e1 + e2) / 2.0
	n.a = e1 - n.position
	n.b = e2 - n.position
	n.teintes = teintes
	n.poteaux = poteaux
	n.decale = decale
	g.add_child(n)
	guirlandes += 1


## La promenade : [u du bord côté ville, u de l'axe de la chaussée, demi-chaussée, u du milieu de la digue].
func _promenade() -> Array:
	var vo := Ville.voie(false, _ville.ligne_cote)
	var axe: float = Ville.axe_u(_ville.ligne_cote)
	return [axe - vo["ecart"] / 2.0, axe + vo["decalage"], vo["chaussee"] / 2.0, axe + 0.08]


func _guirlandes_promenade(g: Node2D, teintes: Array) -> void:
	if _ville.ligne_cote < 0:
		return
	var pr := _promenade()
	var k := 0
	for d in _ville.digues:
		var v: float = d.position.y + 0.2
		while v < d.end.y - 0.1:
			_guirlande(g, Vector2(pr[0] + 0.01, v), Vector2(pr[3], v), teintes, true, k)
			k += 1
			v += 0.42


func _poser_pavoise() -> void:
	var g := _groupe()
	for v in _rues.get("centre", []):
		var a: Vector2i = v["a"]
		var b: Vector2i = v["b"]
		var na := Ville.noeud(a)
		var nb := Ville.noeud(b)
		var k := 0
		for f in [0.3, 0.7]:
			var p := na.lerp(nb, f)
			_guirlande(g, p + Pietons.trottoir(a, b, -1), p + Pietons.trottoir(a, b, 1), TRICOLORE, false, k)
			k += 1
	_guirlandes_promenade(g, TRICOLORE)
	groupes["pavoise"] = [g]


func _figurant(g: Node2D, r: RandomNumberGenerator, p: Vector2, direction: int, noms: Array) -> void:
	var sp := Sprite2D.new()
	sp.texture = _textures[noms[r.randi_range(0, noms.size() - 1)]]
	sp.hframes = 8
	sp.vframes = 8
	sp.centered = false
	sp.offset = -Pietons.PIED
	sp.scale = Vector2.ONE * Pietons.ECHELLE * r.randf_range(0.94, 1.06)
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	sp.position = Ville.ecran(p.x, p.y)
	sp.frame = direction * 8             # immobile : image de repos, tourné vers la chaussée
	g.add_child(sp)


func _poser_greve() -> void:
	var l: Array = []
	var r := RandomNumberGenerator.new()
	r.seed = 1953
	for a in _ville.parcelles:
		var usage: String = a.get("usage", "")
		if not usage in Ville.USAGES_USINE:
			continue
		var g := _groupe()
		g.set_meta("detail", true)
		var u0: float = Ville.bloc_u(a["i"])
		var lu: float = Ville.fin_u(a["i"], a["l"]) - u0
		var v: float = Ville.fin_v(a["j"], a["h"]) + 0.035       # le trottoir devant l'usine, côté bureaux
		var debut := u0 + lu * 0.6
		var fin := u0 + lu * 0.86
		for k in 22:                                             # un attroupement, pas une file : il déborde sur la chaussée
			_figurant(g, r, Vector2(r.randf_range(debut, fin), v + r.randf_range(-0.015, 0.085)), [2, 2, 1, 3, 0, 4][r.randi_range(0, 5)],
					["ouvrier", "ouvrier", "homme_beret", "homme_gris", "homme_brun", "femme_beige"])
			piquets += 1
		for f in [0.25, 0.75]:
			var bd := _Banderole.new()
			bd.position = Ville.ecran(lerpf(debut, fin, f), v - 0.022)
			g.add_child(bd)
		_usines[usage] = g
		l.append(g)
	groupes["greve"] = l


func _poser_course() -> void:
	var g := _groupe()
	_guirlandes_promenade(g, FETE)
	var l: Array = [g]
	if _ville.ligne_cote >= 0 and not _ville.digues.is_empty():
		var pr := _promenade()
		var foule := _groupe()
		foule.set_meta("detail", true)
		var r := RandomNumberGenerator.new()
		r.seed = 1960
		var v0 := 1e9
		var v1 := -1e9
		for d in _ville.digues:
			v0 = minf(v0, d.position.y)
			v1 = maxf(v1, d.end.y)
			var v: float = d.position.y + 0.03
			while v < d.end.y - 0.03:
				# côté ville : dos aux maisons, tournés vers la mer (+u) ; côté digue : tournés vers la ville (-u)
				if r.randf() < 0.8:
					_figurant(foule, r, Vector2(pr[1] - pr[2] - r.randf_range(0.018, 0.05), v), 0, Pietons.SILHOUETTES)
					spectateurs += 1
				if r.randf() < 0.8:
					_figurant(foule, r, Vector2(pr[1] + pr[2] + r.randf_range(0.018, 0.06), v + 0.02), 4, Pietons.SILHOUETTES)
					spectateurs += 1
				v += r.randf_range(0.035, 0.075)
		l.append(foule)
		peloton = _Peloton.new()
		peloton.u = pr[1]
		peloton.demi = pr[2] * 0.72
		peloton.v0 = v0 - 1.2
		peloton.v1 = v1 + 2.6
		peloton.set_meta("detail", true)
		peloton.visible = false
		peloton.modulate = Color(1, 1, 1, 0)
		_ville.add_child(peloton)                                # au-dessus des objets : rien ne passe devant la promenade
		l.append(peloton)
	groupes["course"] = l


# ----------------------------------------------------------------------------- dessins
## Un lot de figurants ou de guirlandes rangé parmi les objets de la ville ; masqué de loin s'il est fait de détails.
class _Groupe extends Node2D:
	var _vu := true

	func regler_vue(voir: bool) -> void:
		if voir == _vu:
			return
		_vu = voir
		for c in get_children():
			c.visible = voir


## Une guirlande de fanions tendue entre deux points, avec ou sans poteaux (au centre, elle tient aux façades).
class _Guirlande extends "res://ville/dessin_fige.gd":
	const HAUT := 104.0
	var a := Vector2.ZERO
	var b := Vector2.ZERO
	var teintes: Array = []
	var poteaux := true
	var decale := 0

	func _formes() -> void:
		var ha := a + Vector2(0, -HAUT)
		var hb := b + Vector2(0, -HAUT)
		if poteaux:
			_d_line(a, ha, Color("4a4038"), 2.5, true)
			_d_line(b, hb, Color("4a4038"), 2.5, true)
		var n := maxi(5, int(a.distance_to(b) / 17.0))
		var fleche := minf(26.0, a.distance_to(b) * 0.09)
		var pts := PackedVector2Array()
		for k in n + 1:
			var f := float(k) / n
			pts.append(ha.lerp(hb, f) + Vector2(0, 4.0 * f * (1.0 - f) * fleche))
		_d_polyline(pts, Color(0.16, 0.14, 0.11, 0.85), 1.3, true)
		for k in n:
			var p0: Vector2 = pts[k]
			var p1: Vector2 = pts[k + 1]
			var c: Color = teintes[(k + decale) % teintes.size()]
			_d_poly(PackedVector2Array([p0.lerp(p1, 0.1), p0.lerp(p1, 0.9), (p0 + p1) / 2.0 + Vector2(0, 13.0)]), c)


## La banderole d'un piquet de grève : un calicot clair tendu entre deux hampes, sans texte lisible à cette taille.
class _Banderole extends "res://ville/dessin_fige.gd":
	func _formes() -> void:
		var e := Vector2(685.0 / 2.0, 685.0 * 0.63 / 2.0).normalized()      # le long du trottoir (+u à l'écran)
		var g := -e * 34.0
		var d := e * 34.0
		_d_line(g, g + Vector2(0, -92), Color("5a4632"), 2.5, true)
		_d_line(d, d + Vector2(0, -92), Color("5a4632"), 2.5, true)
		var toile := PackedVector2Array([g + Vector2(0, -90), d + Vector2(0, -90), d + Vector2(0, -68), g + Vector2(0, -68)])
		_d_poly(toile, Color("ece6d6"))
		_d_polyline(PackedVector2Array([toile[0], toile[1], toile[2], toile[3], toile[0]]), Color(0.25, 0.22, 0.18, 0.7), 1.0, true)
		for k in 2:                                                       # deux lignes d'écriture, en rouge passé
			var y := -84.0 + 8.0 * k
			_d_line(g.lerp(d, 0.1) + Vector2(0, y), g.lerp(d, 0.9 - 0.25 * k) + Vector2(0, y), Color("9c3228"), 2.6, true)


## Le peloton de la course cycliste : une échappée de trois, puis le gros de la troupe, qui remontent la promenade
## d'un bout à l'autre, puis reviennent une demi-minute plus tard (la course tourne en ville).
class _Peloton extends Node2D:
	const VITESSE := 0.42            # côtés d'îlot par seconde (environ 40 km/h à l'échelle des passants)
	const MAILLOTS := [Color("e2b23a"), Color("b8322a"), Color("2f6fa8"), Color("3d8f6a"), Color("f1ece0"), Color("d97a3a"), Color("5a3f7a"), Color("27405e")]
	var u := 0.0                     # axe de la chaussée
	var demi := 0.07                 # demi-largeur roulée
	var v0 := 0.0
	var v1 := 0.0
	var tete := 0.0                  # position (v) du premier coureur
	var attente := 3.0
	var passages := 0
	var coureurs: Array = []         # [retard sur la tête, écart latéral, maillot, phase], du dernier au premier à l'écran
	var _t := 0.0
	var _voir := true

	func _ready() -> void:
		var r := RandomNumberGenerator.new()
		r.seed = 1960
		for k in 3:
			coureurs.append([0.05 * k + r.randf_range(0.0, 0.02), r.randf_range(-0.5, 0.5) * demi, MAILLOTS[(k * 3) % MAILLOTS.size()], r.randf() * TAU])
		for k in 38:
			coureurs.append([0.95 + r.randf_range(0.0, 0.85), r.randf_range(-1.0, 1.0) * demi, MAILLOTS[r.randi_range(0, MAILLOTS.size() - 1)], r.randf() * TAU])
		coureurs.sort_custom(func(a, b): return a[1] - a[0] < b[1] - b[0])     # les plus loin de l'œil d'abord
		tete = v0

	func avancer(delta: float, voir: bool) -> void:
		_voir = voir
		if attente > 0.0:
			attente -= delta
			if attente <= 0.0:
				tete = v0
			return
		_t += delta
		tete += VITESSE * delta
		if tete - 1.9 > v1:
			attente = 26.0
			passages += 1
		queue_redraw()

	func _draw() -> void:
		if attente > 0.0 or not _voir:
			return
		var e := Vector2(-685.0 / 2.0, 685.0 * 0.63 / 2.0).normalized()      # sens de la course (+v) à l'écran
		for c in coureurs:
			var v: float = tete - c[0]
			if v < v0 or v > v1:
				continue
			var bord := clampf(minf(v - v0, v1 - v) / 0.8, 0.0, 1.0)         # ils paraissent et s'effacent aux bouts
			var p := Vector2((u + c[1] - v) * 685.0 / 2.0, (u + c[1] + v) * 685.0 * 0.63 / 2.0)
			draw_set_transform(p, 0.0, Vector2(1.45, 1.45))
			var maillot: Color = c[2]
			maillot.a = bord
			var noir := Color(0.13, 0.12, 0.11, bord)
			var peau := Color(0.83, 0.63, 0.48, bord)
			var ar := -e * 9.0 + Vector2(0, -7.0)
			var av := e * 9.0 + Vector2(0, -7.0)
			draw_circle(Vector2(0, 1), 9.0, Color(0, 0, 0, 0.13 * bord))                  # l'ombre
			draw_arc(ar, 7.0, 0.0, TAU, 14, noir, 1.4, true)                         # les roues
			draw_arc(av, 7.0, 0.0, TAU, 14, noir, 1.4, true)
			var selle := -e * 4.0 + Vector2(0, -19.0)
			var guidon := e * 8.0 + Vector2(0, -19.0)
			var pedalier := Vector2(0, -8.0)
			draw_line(ar, selle, noir, 1.3, true)                                    # le cadre
			draw_line(selle, pedalier, noir, 1.3, true)
			draw_line(pedalier, guidon, noir, 1.3, true)
			draw_line(guidon, av, noir, 1.3, true)
			var tour: float = _t * 9.0 + c[3]
			var pied := pedalier + Vector2(cos(tour) * 3.2, sin(tour) * 3.2)
			draw_line(selle + Vector2(0, -1), pied, Color(0.2, 0.2, 0.22, bord), 2.6, true)    # la jambe
			var epaules := e * 5.5 + Vector2(0, -28.0)
			draw_line(selle + Vector2(0, -2), epaules, maillot, 5.2, true)            # le dos, couché sur la machine
			draw_line(epaules, guidon + Vector2(0, -1), peau, 2.0, true)              # les bras
			draw_circle(epaules + e * 3.5 + Vector2(0, -3.5), 3.3, peau)              # la tête
			draw_arc(epaules + e * 3.5 + Vector2(0, -4.2), 3.0, PI, TAU, 8, Color(maillot.r * 0.8, maillot.g * 0.8, maillot.b * 0.8, bord), 2.0, true)   # la casquette
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
