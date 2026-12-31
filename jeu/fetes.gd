# Les décors de 1961 à 1975 qui restent en place (0.17a1), appelés par jeu/chronique.gd :
#   « foraine »  (printemps 1962) : la fête foraine sur la digue — grande roue, manège, chaises volantes, autos
#                tamponneuses, baraques, caravanes, guirlandes, et du monde ;
#   « pietonne » (à partir du printemps 1972) : une rue du centre rendue aux piétons — dalles, jardinières, bancs, terrasses.
#   « lune »     (juillet 1969) : la nuit tombe sur la ville et chaque façade luit du bleu d'un poste de télévision.
# Les cortèges (rallye, flamme, défilé) sont dans jeu/tour.gd. Images : outils/foraine/.
extends RefCounted

const Ville = preload("res://ville/ville.gd")
const Pietons = preload("res://jeu/pietons.gd")
const Mobilier = preload("res://jeu/mobilier.gd")
const Chronique = preload("res://jeu/chronique.gd")
const PX := 36.0                     # pixels par mètre des planches de la fête
const DOSSIER := "res://assets/foraine/"
const NUIT := Color(0.30, 0.35, 0.58)

var lieu_foraine := Vector2.ZERO     # où regarder (plan)
var lieu_pietonne := Vector2.ZERO
var rue_pietonne: Array = []         # ses deux carrefours
var obstacles: Array = []            # la place que prend la fête sur la digue
var compte := {}
var _ville: Ville
var _rues: Dictionary
var _textures: Dictionary
var _tournants: Array = []           # manèges : ce qui a une méthode tourner(delta)
var _t := 0.0


func _init(ville: Ville, rues: Dictionary, textures: Dictionary) -> void:
	_ville = ville
	_rues = rues
	_textures = textures


func avancer(delta: float, voir: bool) -> void:
	if voir:
		for m in _tournants:
			if m.is_visible_in_tree():
				m.tourner(delta)


# ----------------------------------------------------------------------------- la fête foraine
static func _image(nom: String, images: int, decalage: float) -> Sprite2D:
	var sp := Sprite2D.new()
	sp.texture = load(DOSSIER + nom + ".png")
	sp.hframes = images
	sp.centered = false
	var c := sp.texture.get_height()
	sp.offset = -Vector2(c / 2.0, c / 2.0 + decalage)
	sp.scale = Vector2.ONE * Ville.echelle_vehicule(PX)
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return sp


func _poser(g: Node2D, n: Node2D, p: Vector2, prise: Vector2) -> void:
	n.position = Ville.ecran(p.x, p.y)
	g.add_child(n)
	if prise != Vector2.ZERO:
		obstacles.append(Rect2(p - prise / 2.0, prise))


## Rend les groupes à montrer. groupe : fabrique de groupes (jeu/chronique.gd).
func foraine(groupe: Callable) -> Array:
	if (_ville.ligne_cote < 0 or _ville.digues.size() < 3) and _ville.champ_de_foire.size() < 3:
		return []
	var g: Node2D = groupe.call()
	# 0.18a2 : sur la digue s'il y en a une, sinon dans le pré gardé pour elle au bord de la ville
	var lieux: Array = _ville.digues if _ville.champ_de_foire.is_empty() else _ville.champ_de_foire
	var k: int = clampi(lieux.size() / 2 - 1, 1, lieux.size() - 2)
	var a: Rect2 = lieux[k - 1]
	var b: Rect2 = lieux[k]
	var c: Rect2 = lieux[k + 1]
	lieu_foraine = b.get_center()
	var roue := _Roue.new()
	_poser(g, roue, Vector2(b.position.x + 0.40, b.get_center().y), Vector2(0.27, 0.66))
	_tournants.append(roue)
	var m := _Tournant.new()
	m.monter(_image("manege", 8, 70.0), 8.0)
	_poser(g, m, Vector2(a.position.x + 0.37, a.position.y + 0.30), Vector2(0.46, 0.46))
	_tournants.append(m)
	var ch := _Tournant.new()
	ch.monter(_image("chaises", 8, 100.0), 11.0)
	_poser(g, ch, Vector2(a.position.x + 0.36, a.end.y - 0.29), Vector2(0.44, 0.44))
	_tournants.append(ch)
	_poser(g, _image("autos", 1, 60.0), Vector2(c.position.x + 0.40, c.position.y + 0.40), Vector2(0.44, 0.70))
	for s in [["stand_tir", b, 0.17, 0.17], ["stand_confiserie", b, 0.17, 0.94], ["stand_loterie", c, 0.30, 0.95], ["stand_confiserie", a, 0.10, 0.56]]:
		var r: Rect2 = s[1]
		_poser(g, _image(s[0], 1, 40.0), r.position + Vector2(s[2], s[3]), Vector2(0.20, 0.27))
	for s in [["caravane_creme", a, 0.10, 0.18], ["caravane_vert", c, 0.09, 0.70], ["caravane_creme", c, 0.09, 0.34]]:
		var r: Rect2 = s[1]
		_poser(g, _image(s[0], 1, 30.0), r.position + Vector2(s[2], s[3]), Vector2(0.13, 0.33))
	# les guirlandes, d'un bord de la digue à l'autre
	var n := 0
	for d in [a, b, c]:
		for f in [0.04, 0.50, 0.96]:
			var gl := Chronique._Guirlande.new()
			var e1 := Ville.ecran(d.position.x + 0.02, lerpf(d.position.y, d.end.y, f))
			var e2 := Ville.ecran(d.end.x - 0.02, lerpf(d.position.y, d.end.y, f))
			gl.position = (e1 + e2) / 2.0
			gl.a = e1 - gl.position
			gl.b = e2 - gl.position
			gl.teintes = Chronique.FETE
			gl.decale = n
			g.add_child(gl)
			n += 1
	# le monde : autour des manèges et devant les baraques, jamais dedans
	var foule: Node2D = groupe.call()
	foule.set_meta("detail", true)
	var r := RandomNumberGenerator.new()
	r.seed = 1962
	var gens := 0
	for d in [a, b, c]:
		for essai in 90:
			var p := Vector2(r.randf_range(d.position.x + 0.03, d.end.x - 0.03), r.randf_range(d.position.y + 0.02, d.end.y - 0.02))
			if obstacles.any(func(o: Rect2): return o.grow(0.012).has_point(p)):
				continue
			_figurant(foule, r, p, r.randi_range(0, 7))
			gens += 1
			if gens % 23 == 0:
				var bal := _Ballons.new()
				bal.graine = gens
				bal.position = Ville.ecran(p.x, p.y) + Vector2(4, 0)
				foule.add_child(bal)
	compte["foraine"] = {"obstacles": obstacles.size(), "gens": gens}
	return [g, foule]


func _figurant(g: Node2D, r: RandomNumberGenerator, p: Vector2, direction: int, noms: Array = Pietons.SILHOUETTES) -> void:
	var sp := Sprite2D.new()
	sp.texture = _textures[noms[r.randi_range(0, noms.size() - 1)]]
	sp.hframes = 8
	sp.vframes = 8
	sp.centered = false
	sp.offset = -Pietons.PIED
	sp.scale = Vector2.ONE * Pietons.ECHELLE * r.randf_range(0.94, 1.06)
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	sp.position = Ville.ecran(p.x, p.y)
	sp.frame = direction * 8
	g.add_child(sp)


## La grande roue : ses jambes sont des images ; le disque, dessiné de face, tourne puis se couche dans le plan de la carte ;
## les nacelles restent droites.
class _Roue extends Node2D:
	const METRE := 1.42 / 28.0           # un mètre de la fête, en côtés d'îlot
	const RAYON := 10.0
	const AXE := 11.6
	const EPAIS := 0.8                   # du milieu à chaque jante
	const NACELLES := 12
	const TOUR := 34.0                   # secondes par tour
	var angle := 0.0
	var _disques: Array = []
	var _nacelles: Array = []
	var _v := Vector2.ZERO               # un mètre le long de la digue, à l'écran
	var _u := Vector2.ZERO               # un mètre vers la mer
	var _h := Vector2.ZERO               # un mètre vers le haut

	func _init() -> void:
		_v = Ville.ecran(0.0, METRE)
		_u = Ville.ecran(METRE, 0.0)
		_h = Vector2(0.0, -Ville.echelle_vehicule(1.0) * sqrt(1.0 - Ville.K * Ville.K))
		add_child(load("res://jeu/fetes.gd")._image("roue_arriere", 1, 160.0))
		_disque(-EPAIS)
		for k in NACELLES:
			var sp: Sprite2D = load("res://jeu/fetes.gd")._image(["nacelle_rouge", "nacelle_jaune", "nacelle_bleu"][k % 3], 1, 30.0)
			add_child(sp)
			_nacelles.append(sp)
		_disque(EPAIS)
		add_child(load("res://jeu/fetes.gd")._image("roue_avant", 1, 160.0))
		tourner(0.0)

	func _disque(ecart: float) -> void:
		var plan := Node2D.new()
		var tex: Texture2D = load(DOSSIER + "roue.png")
		plan.transform = Transform2D(_v / 28.0, -_h / 28.0, _u * ecart + _h * AXE)      # 28 px de l'image par mètre
		var sp := Sprite2D.new()
		sp.texture = tex
		sp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		if ecart < 0.0:
			sp.modulate = Color(0.78, 0.76, 0.74)
		plan.add_child(sp)
		add_child(plan)
		_disques.append(sp)

	func tourner(delta: float) -> void:
		angle = fmod(angle + delta * TAU / TOUR, TAU)
		for sp in _disques:
			sp.rotation = angle
		for k in _nacelles.size():
			var a := angle + TAU * k / _nacelles.size()
			# l'image du disque a ses y vers le bas ; la nacelle pend sous la jante
			_nacelles[k].position = _v * cos(a) * RAYON - _h * sin(a) * RAYON + _h * (AXE - 2.0)


## Un manège en huit images.
class _Tournant extends Node2D:
	var _sp: Sprite2D
	var _allure := 8.0
	var _k := 0.0

	func monter(sp: Sprite2D, allure: float) -> void:
		_sp = sp
		_allure = allure
		add_child(sp)

	func tourner(delta: float) -> void:
		_k = fmod(_k + delta * _allure, 8.0)
		var f := int(_k)
		if f != _sp.frame:
			_sp.frame = f


## Un marchand de ballons : la grappe au bout de ses ficelles.
class _Ballons extends "res://ville/dessin_fige.gd":
	const TEINTES := [Color("c8452f"), Color("e2b23a"), Color("2f6fa8"), Color("3d8f6a"), Color("d97a3a"), Color("f1ece0")]
	var graine := 0

	func _formes() -> void:
		var r := RandomNumberGenerator.new()
		r.seed = graine
		var main := Vector2(6, -44)
		for k in 9:
			var p := main + Vector2(r.randf_range(-15, 15), -34.0 + r.randf_range(-15, 12))
			_d_line(main, p, Color(0.25, 0.22, 0.2, 0.7), 0.8)
			var c: Color = TEINTES[(k + graine) % TEINTES.size()]
			_d_circle(p, 6.4, c.darkened(0.12))
			_d_circle(p + Vector2(-0.8, -0.8), 5.4, c)
			_d_circle(p + Vector2(-2.2, -2.4), 1.5, c.lightened(0.55))


# ----------------------------------------------------------------------------- la rue piétonne
## La rue du centre la plus proche de la mairie que rien de haut ne cache (une place ou un terrain ouvert du côté de l'œil, des
## façades de l'autre) : [carrefour, carrefour], ou [].
func choisir_rue(circulation) -> Array:
	var centre: Vector2 = Ville.plan(_ville.centre_quartier("centre"))
	var cand := []
	for v in _rues.get("centre", []):
		var a: Vector2i = v["a"]
		var b: Vector2i = v["b"]
		if not circulation.a_voie(a, b) or not (Ville.voie(a.y == b.y, a.y if a.y == b.y else a.x)["type"] in ["rue", "ruelle"]):
			continue
		var m := (Ville.noeud(a) + Ville.noeud(b)) / 2.0
		var n := Vector2(0, 1) if a.y == b.y else Vector2(1, 0)
		var derriere: Dictionary = _ville.parcelle_au_sol(Ville.ecran(m.x - n.x * 0.62, m.y - n.y * 0.62))
		var devant: Dictionary = _ville.parcelle_au_sol(Ville.ecran(m.x + n.x * 0.62, m.y + n.y * 0.62))
		if derriere.is_empty() or devant.is_empty() or String(derriere["id"]).begins_with("t") or derriere.get("lieu", "") != "" or derriere["quartier"] != "centre":
			continue                                     # des façades au fond…
		var terrain: bool = String(devant["id"]).begins_with("t") and devant.get("usage", "") in ["", "concession"]
		if terrain or _ville.decors.has(Vector2i(devant["i"], devant["j"])):      # … et rien de haut devant : on la voit
			cand.append([m.distance_to(centre) + (0.0 if terrain else 3.0), a, b])
	cand.sort_custom(func(x, y): return x[0] < y[0])
	return [cand[0][1], cand[0][2]] if not cand.is_empty() else []


func pietonne(groupe: Callable, circulation) -> Array:
	rue_pietonne = choisir_rue(circulation)
	if rue_pietonne.is_empty():
		return []
	var a: Vector2 = Ville.noeud(rue_pietonne[0])
	var b: Vector2 = Ville.noeud(rue_pietonne[1])
	var selon_u: bool = rue_pietonne[0].y == rue_pietonne[1].y
	var vo := Ville.voie(selon_u, rue_pietonne[0].y if selon_u else rue_pietonne[0].x)
	var t := (b - a).normalized()
	var n := Vector2(0, 1) if selon_u else Vector2(1, 0)
	var axe: Vector2 = n * float(vo["decalage"])
	lieu_pietonne = (a + b) / 2.0
	var demi: float = float(vo["chaussee"]) / 2.0 + 0.004
	var lon := a.distance_to(b)
	var marge := 0.15                                    # la rue transversale garde ses voitures
	# les dalles, à plat dans le plan de la ville, sous tout ce qui tient debout
	var sol := _Dalles.new()
	sol.origine = a + axe + t * marge - n * demi
	sol.long = t * (lon - 2.0 * marge)
	sol.large = n * demi * 2.0
	sol.modulate = Color(1, 1, 1, 0)
	sol.visible = false
	_ville.add_child(sol)
	_ville.move_child(sol, _ville.objets.get_index())
	var g: Node2D = groupe.call()
	var r := RandomNumberGenerator.new()
	r.seed = 1972
	var poser := func(nom: String, f: float, w: float):
		var p: Vector2 = a + axe + t * lon * f + n * demi * w
		var sp := Sprite2D.new()
		sp.texture = load("res://assets/mobilier/%s.png" % nom)
		sp.centered = false
		sp.offset = -(Mobilier.PIEDS[nom] as Vector2)
		sp.scale = Vector2.ONE * Mobilier.ECHELLE
		sp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		sp.position = Ville.ecran(p.x, p.y)
		g.add_child(sp)
	for f in [0.18, 0.82]:                               # trois bacs barrent l'entrée aux voitures
		for w in [-0.62, 0.0, 0.62]:
			poser.call("jardiniere", f, w)
	for f in [0.34, 0.66]:
		poser.call("banc_beton", f, 0.0)
	poser.call("reverbere_boule", 0.42, 0.0)
	poser.call("reverbere_boule", 0.58, 0.0)
	for f in [0.28, 0.50, 0.73]:                         # les terrasses, contre les façades
		var te := _Terrasse.new()
		te.graine = int(f * 100)
		var p: Vector2 = a + axe + t * lon * f - n * demi * 0.55
		te.position = Ville.ecran(p.x, p.y)
		te.t = Ville.ecran(t.x, t.y)
		te.n = Ville.ecran(n.x, n.y)
		g.add_child(te)
	var foule: Node2D = groupe.call()
	foule.set_meta("detail", true)
	for k in 26:
		var p: Vector2 = a + axe + t * lon * r.randf_range(0.17, 0.83) + n * demi * r.randf_range(-0.1, 0.95)
		_figurant(foule, r, p, r.randi_range(0, 7))
	compte["pietonne"] = 26
	return [sol, g, foule]


## Un pavage clair à deux tons, avec une bande au milieu.
class _Dalles extends "res://ville/dessin_fige.gd":
	var origine := Vector2.ZERO
	var long := Vector2.ZERO
	var large := Vector2.ZERO

	func _dalle(x0: float, x1: float, y0: float, y1: float, c: Color) -> void:
		var pts := PackedVector2Array()
		for q in [[x0, y0], [x1, y0], [x1, y1], [x0, y1]]:
			var p: Vector2 = origine + long * q[0] + large * q[1]
			pts.append(Ville.ecran(p.x, p.y))
		_d_poly(pts, c)

	func _formes() -> void:
		_dalle(0.0, 1.0, 0.0, 1.0, Color(0.70, 0.64, 0.55))
		var r := RandomNumberGenerator.new()
		r.seed = 72
		var nx := 26
		var ny := 6
		for i in nx:
			for j in ny:
				var c := Color(0.755, 0.70, 0.61) if (i + j) % 2 == 0 else Color(0.70, 0.60, 0.52)
				c = c.darkened(r.randf_range(0.0, 0.08))
				_dalle((i + 0.04) / nx, (i + 0.96) / nx, (j + 0.05) / ny, (j + 0.95) / ny, c)
		_dalle(0.0, 1.0, 0.485, 0.515, Color(0.55, 0.40, 0.35))
		for s in [0.0, 0.975]:
			_dalle(0.0, 1.0, s, s + 0.025, Color(0.50, 0.45, 0.40))


## Une terrasse de café : trois guéridons, leurs chaises, un parasol.
class _Terrasse extends "res://ville/dessin_fige.gd":
	const TOILES := [Color("c8452f"), Color("d99a2b"), Color("3d7f6a")]
	var graine := 0
	var t := Vector2.RIGHT               # un côté d'îlot le long de la rue, à l'écran
	var n := Vector2.DOWN                # un côté d'îlot en travers

	func _formes() -> void:
		for k in 3:
			var c: Vector2 = t * 0.055 * (k - 1)
			_d_circle(c + Vector2(0, 1), 9.0, Color(0, 0, 0, 0.14))
			for s in [-1.0, 1.0]:
				var ch: Vector2 = c + t * 0.017 * float(s)
				_d_line(ch, ch + Vector2(0, -9), Color("3a3f45"), 2.0)
				_d_line(ch + Vector2(-4, -9), ch + Vector2(4, -9), Color("c8452f") if graine % 2 == 0 else Color("e8dcc0"), 3.2)
				_d_line(ch + t.normalized() * 4.0 * float(s) + Vector2(0, -9), ch + t.normalized() * 4.0 * float(s) + Vector2(0, -19), Color("3a3f45"), 1.8)
			_d_line(c, c + Vector2(0, -14), Color("4a4f55"), 2.0)
			_d_circle(c + Vector2(0, -15), 6.0, Color("efe8d8"))
			if k == 1:
				var h: Vector2 = c + Vector2(0, -52)
				_d_line(c + Vector2(0, -14), h, Color("6b5a46"), 2.0)
				var toile: Color = TOILES[graine % 3]
				var bord := []
				for q in 12:
					var an := TAU * q / 12.0
					bord.append(h + Vector2(cos(an) * 27.0, sin(an) * 27.0 * 0.63) + Vector2(0, 11))
				for q in 12:
					_d_poly(PackedVector2Array([h, bord[q], bord[(q + 1) % 12]]), toile if q % 2 == 0 else Color("f3ead6"))


# ----------------------------------------------------------------------------- la nuit de la Lune
## Une lueur de télévision sur les façades des maisons qui ont une antenne. toits : jeu/antennes.gd. Un seul maillage, en
## lumière ajoutée ; chaque fenêtre tremble à son rythme.
static func lueurs(toits: Array, nuit: Color) -> Node2D:
	var n := _Lueurs.new()
	n.modulate = Color(1.0 / nuit.r, 1.0 / nuit.g, 1.0 / nuit.b)       # la nuit teinte tout ce qui est dessous, pas la lumière
	var r := RandomNumberGenerator.new()
	r.seed = 1969
	var images := {}
	for t in toits:
		if not is_instance_valid(t["sp"]):
			continue
		var sp: Sprite2D = t["sp"]
		if not sp.visible or sp.texture == null:
			continue
		var tex := sp.texture
		if not images.has(tex):
			var im := tex.get_image()
			if im != null and im.is_compressed():
				im.decompress()
			images[tex] = _fenetres(im, r) if im != null else []
		for f in images[tex]:
			if r.randf() < 0.62:
				var p: Vector2 = sp.position + (sp.offset + Vector2(f[0]) + Vector2(0.5, 0.5)) * sp.scale
				n.fenetres.append([p, f[1], r.randf(), float(f[2]) * sp.scale.x])
	return n


## Les fenêtres d'un dessin de bâtiment : des taches sombres bordées de mur clair, dans la moitié basse de l'image.
## [[pixel, sens de la façade (±1), hauteur]].
static func _fenetres(im: Image, r: RandomNumberGenerator) -> Array:
	var out := []
	var w := im.get_width()
	var h := im.get_height()
	var u := im.get_used_rect()
	var lum := func(x: int, y: int) -> float:
		if x < 0 or y < 0 or x >= w or y >= h:
			return -1.0
		var c := im.get_pixel(x, y)
		return c.get_luminance() if c.a > 0.9 else -1.0
	for essai in 900:
		if out.size() >= 9:
			break
		var x := u.position.x + r.randi_range(int(u.size.x * 0.08), int(u.size.x * 0.92))
		var y := u.position.y + r.randi_range(int(u.size.y * 0.42), int(u.size.y * 0.90))
		var ici: float = lum.call(x, y)
		if ici < 0.0 or ici > 0.26:
			continue
		var haut := 0
		var clair := 0
		for d in [[-1, 0], [1, 0], [0, -1], [0, 1]]:
			for k in range(3, 15):
				var l: float = lum.call(x + d[0] * k, y + d[1] * k)
				if l > ici + 0.18:
					clair += 1
					haut += k if d[0] == 0 else 0
					break
		if clair < 4 or out.any(func(o): return Vector2(o[0]).distance_to(Vector2(x, y)) < 26.0):
			continue
		out.append([Vector2i(x, y), 1.0 if x < u.position.x + u.size.x * 0.5 else -1.0, clampf(haut, 7.0, 20.0)])
	return out


class _Lueurs extends "res://ville/dessin_fige.gd":
	const SHADER := """shader_type canvas_item;
render_mode blend_add, unshaded;
void fragment() {
	float p = UV.x * 6.2832;
	float a = 0.72 + 0.16 * sin(TIME * (3.1 + 4.0 * fract(UV.x * 7.3)) + p) + 0.12 * sin(TIME * 11.0 * fract(UV.x * 3.7) + p * 2.0);
	COLOR = vec4(COLOR.rgb * a, COLOR.a);
}"""
	var fenetres: Array = []             # [place, sens de la façade, phase, hauteur]

	func _ready() -> void:
		var m := ShaderMaterial.new()
		m.shader = Shader.new()
		m.shader.code = SHADER
		material = m

	func _formes() -> void:
		for f in fenetres:
			uv_courant = Vector2(f[2], 0.0)
			var p: Vector2 = f[0]
			var hh: float = f[3] * 0.5
			var lg: float = hh * 0.62
			var pente: float = 0.63 * float(f[1])
			var c := Color(0.42, 0.62, 1.0) if f[2] > 0.18 else Color(1.0, 0.78, 0.42)      # quelques lampes, surtout des postes
			for e in [[2.6, 0.10], [1.6, 0.18], [1.0, 0.85]]:
				var a: float = lg * e[0]
				var b: float = hh * e[0]
				_d_poly(PackedVector2Array([p + Vector2(-a, -b - pente * a), p + Vector2(a, -b + pente * a), p + Vector2(a, b + pente * a), p + Vector2(-a, b - pente * a)]),
						Color(c.r, c.g, c.b, e[1]))
		uv_courant = Vector2.ZERO
