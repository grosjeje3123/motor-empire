# Le calendrier de la ville (0.9a9) : de petits événements, mois par mois, qui se voient en ville sans rien changer aux
# comptes. Ils suivent le mois affiché (le temps passe mois par mois depuis la 0.9a7).
#   février   : le carnaval, une bande en costumes et parapluies de toutes les couleurs sur le front de mer ;
#   mai       : le 1er mai, des marchands de muguet aux carrefours ;
#   juillet   : le 14 Juillet, la ville pavoisée et un défilé aérien qui laisse ses fumées bleu, blanc, rouge ;
#   septembre : la braderie, des étals le long des rues du centre ;
#   décembre  : Noël, un grand sapin sur la place de la mairie, le Père Noël et les enfants, des guirlandes d'ampoules.
# Posé à la première demande, montré ou retiré en fondu. Pur habillage.
extends RefCounted

const Ville = preload("res://ville/ville.gd")
const Pietons = preload("res://jeu/pietons.gd")
const Chronique = preload("res://jeu/chronique.gd")
const Meeting = preload("res://jeu/meeting.gd")
const ZOOM_MINI := 0.14
const EVENEMENTS := {1: "carnaval", 4: "muguet", 6: "quatorze", 8: "braderie", 11: "noel"}
const NOMS := {"carnaval": "Carnaval", "muguet": "1er mai", "quatorze": "14 Juillet", "braderie": "Braderie", "noel": "Noël"}

var annee := 1950                    # 0.16a3 : les avions du défilé sont ceux de l'année
var mois := -1                       # mois montré (0 : janvier)
var actif := ""                      # événement montré
var groupes := {}                    # événement -> [nœuds]
var defile: Node2D                   # le défilé aérien du 14 Juillet
var bande: Node2D                    # le carnaval
var compte := {}                     # événement -> nombre d'éléments posés (contrôles)
var _ville: Ville
var _rues: Dictionary
var _textures: Dictionary
var _fondus := {}


func _init(ville: Ville, rues: Dictionary, textures: Dictionary) -> void:
	_ville = ville
	_rues = rues
	_textures = textures


## m : mois de l'année (0 à 11), ou -1 pour tout retirer.
func regler(m: int, hote: Node) -> void:
	if m == mois:
		return
	mois = m
	var ev: String = EVENEMENTS.get(m, "")
	if ev == actif:
		return
	actif = ev
	if ev != "" and not groupes.has(ev):
		call("_poser_" + ev)
	for e in groupes:
		var oui: bool = e == ev
		if _fondus.has(e) and _fondus[e].is_valid():
			_fondus[e].kill()
		var f := hote.create_tween()
		f.set_parallel(true)
		_fondus[e] = f
		for n in groupes[e]:
			if oui:
				n.visible = true
			f.tween_property(n, "modulate:a", 1.0 if oui else 0.0, 3.0)
		if not oui:
			var l: Array = groupes[e]
			f.chain().tween_callback(func():
				for n in l:
					n.visible = false)


func avancer(delta: float, zoom: float) -> void:
	var voir := zoom >= ZOOM_MINI
	if actif == "quatorze" and defile != null:
		if defile.annee != annee:
			defile.annee = annee
			defile._tex = null
		defile.avancer(delta)
		for c in groupes["quatorze"][0].get_children():      # 0.11a4 : de loin, des fanions de deux pixels
			c.visible = voir
	if actif == "carnaval" and bande != null:
		bande.avancer(delta, voir)
	if actif == "noel" or actif == "braderie" or actif == "muguet":
		for n in groupes.get(actif, []):
			if n.has_meta("detail"):
				for c in n.get_children():
					c.visible = voir


# ----------------------------------------------------------------------------- pose
func _groupe(detail := true) -> Node2D:
	var g := Node2D.new()
	g.y_sort_enabled = true
	g.visible = false
	g.modulate = Color(1, 1, 1, 0)
	if detail:
		g.set_meta("detail", true)
	_ville.objets.add_child(g)
	return g


func _figurant(g: Node2D, r: RandomNumberGenerator, p: Vector2, direction: int, noms: Array) -> Sprite2D:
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
	return sp


## La place de la mairie (centre, dans le plan), ou le centre du quartier du centre à défaut.
func _place() -> Vector2:
	for k in _ville.decors:
		if _ville.decors[k] == "place":
			return Vector2(Ville.bloc_u(k.x) + 0.5, Ville.bloc_v(k.y) + 0.5)
	return Ville.plan(_ville.centre_quartier("centre"))


## Les rues du centre (et d'un autre quartier si demandé), en segments [a, b] de nœuds.
func _voies(quartiers: Array) -> Array:
	var out := []
	for q in quartiers:
		for v in _rues.get(q, []):
			out.append([v["a"], v["b"]])
	return out


func _guirlandes(g: Node2D, teintes: Array, ampoules: bool) -> int:
	var n := 0
	for v in _voies(["centre"]):
		var a: Vector2i = v[0]
		var b: Vector2i = v[1]
		for f in [0.33, 0.67]:
			var p := Ville.noeud(a).lerp(Ville.noeud(b), f)
			var e1 := Ville.ecran((p + Pietons.trottoir(a, b, -1)).x, (p + Pietons.trottoir(a, b, -1)).y)
			var e2 := Ville.ecran((p + Pietons.trottoir(a, b, 1)).x, (p + Pietons.trottoir(a, b, 1)).y)
			var gl: Node2D = _Ampoules.new() if ampoules else Chronique._Guirlande.new()
			gl.position = (e1 + e2) / 2.0
			gl.a = e1 - gl.position
			gl.b = e2 - gl.position
			gl.teintes = teintes
			if not ampoules:
				gl.poteaux = false
				gl.decale = n
			g.add_child(gl)
			n += 1
	return n


func _poser_quatorze() -> void:
	var g := _groupe(false)
	compte["quatorze"] = _guirlandes(g, Chronique.TRICOLORE, false)
	defile = _Defile.new()
	defile.u0 = -2.0
	defile.v0 = Ville.axe_v(_ville.gh) * 0.5       # 0.16a3 : dans l'axe des rues, l'angle sous lequel les avions sont dessinés
	defile.u1 = Ville.axe_u(_ville.gw) + 2.0
	defile.v1 = Ville.axe_v(_ville.gh) * 0.5
	defile.visible = false
	defile.modulate = Color(1, 1, 1, 0)
	_ville.add_child(defile)                 # au-dessus de tout
	groupes["quatorze"] = [g, defile]


func _poser_noel() -> void:
	var g := _groupe()
	var place := _place() + Vector2(-0.3, 0.3)        # dans un coin de la place, devant la halle
	var sapin := _Sapin.new()
	sapin.position = Ville.ecran(place.x, place.y)
	g.add_child(sapin)
	var r := RandomNumberGenerator.new()
	r.seed = 1225
	var pere := _PereNoel.new()
	var pp := place + Vector2(0.22, 0.16)
	pere.position = Ville.ecran(pp.x, pp.y)
	g.add_child(pere)
	for k in 9:                                  # les enfants qui attendent leur tour, et quelques parents
		var q := pp + Vector2(-0.06 - 0.045 * k, 0.02 + r.randf_range(-0.02, 0.02))
		_figurant(g, r, q, 2, ["enfant", "enfant", "enfant", "femme_beige", "homme_gris"])
	var lum := _groupe(false)
	compte["noel"] = _guirlandes(lum, [Color("f4d35e"), Color("e4572e"), Color("76b041"), Color("4c9fd8")], true)
	groupes["noel"] = [g, lum]


func _poser_braderie() -> void:
	var g := _groupe()
	var r := RandomNumberGenerator.new()
	r.seed = 1952
	var n := 0
	for v in _voies(["centre", "residentiel"]):
		if r.randf() > 0.55:
			continue
		var a: Vector2i = v[0]
		var b: Vector2i = v[1]
		for cote in [-1, 1]:
			var f := 0.2
			while f < 0.85:
				var p := Ville.noeud(a).lerp(Ville.noeud(b), f) + Pietons.trottoir(a, b, cote) * 0.92
				var e := _Etal.new()
				e.position = Ville.ecran(p.x, p.y)
				e.teinte = [Color("b8322a"), Color("2f6fa8"), Color("3d8f6a"), Color("e2b23a")][r.randi_range(0, 3)]
				e.marchandise = r.randi_range(0, 2)
				g.add_child(e)
				n += 1
				if r.randf() < 0.6:
					_figurant(g, r, p + Pietons.trottoir(a, b, cote) * 0.25, r.randi_range(0, 7), Pietons.SILHOUETTES)
				f += r.randf_range(0.11, 0.18)
	compte["braderie"] = n
	groupes["braderie"] = [g]


func _poser_muguet() -> void:
	var g := _groupe()
	var r := RandomNumberGenerator.new()
	r.seed = 501
	var n := 0
	var vus := {}
	for v in _voies(["centre", "residentiel", "ouvrier", "bourgeois"]):
		var a: Vector2i = v[0]
		if vus.has(a) or r.randf() > 0.35:
			continue
		vus[a] = true
		var p := Ville.noeud(a) + Pietons.trottoir(a, v[1], 1) * 1.1 + Vector2(0.05, 0.05)
		var e := _Muguet.new()
		e.position = Ville.ecran(p.x, p.y)
		g.add_child(e)
		_figurant(g, r, p + Vector2(0.03, 0.0), 2, ["femme_beige", "femme_verte", "enfant", "homme_beret"])
		n += 1
	compte["muguet"] = n
	groupes["muguet"] = [g]


func _poser_carnaval() -> void:
	var grande_rue: Array = _ville.rues_de_fete.get(false, [])      # 0.18a2 : sans mer, le cortège prend une grande rue
	if (_ville.ligne_cote < 0 or _ville.digues.is_empty()) and grande_rue.is_empty():
		groupes["carnaval"] = []
		return
	var ligne: int = _ville.ligne_cote if grande_rue.is_empty() else grande_rue[0]
	var vo := Ville.voie(false, ligne)
	bande = _Bande.new()
	bande.u = Ville.axe_u(ligne) + vo["decalage"]
	var v0 := 1e9 if grande_rue.is_empty() else Ville.axe_v(grande_rue[1])
	var v1 := -1e9 if grande_rue.is_empty() else Ville.axe_v(grande_rue[1] + grande_rue[2])
	for d in _ville.digues:
		v0 = minf(v0, d.position.y)
		v1 = maxf(v1, d.end.y)
	bande.v0 = v0
	bande.v1 = v1
	bande.textures = _textures
	bande.y_sort_enabled = true
	bande.visible = false
	bande.modulate = Color(1, 1, 1, 0)
	_ville.objets.add_child(bande)
	bande.peupler()
	compte["carnaval"] = bande.get_child_count()
	groupes["carnaval"] = [bande]


# ----------------------------------------------------------------------------- dessins
## Une guirlande d'ampoules de couleur en travers de la rue (Noël).
class _Ampoules extends "res://ville/dessin_fige.gd":
	var a := Vector2.ZERO
	var b := Vector2.ZERO
	var teintes: Array = []
	var _t := 0.0

	func _process(delta: float) -> void:
		if is_visible_in_tree():
			_t += delta
			if fposmod(_t, 0.8) < delta:
				queue_redraw()

	func _cle() -> Variant:                 # une variante par décalage des couleurs, gardée en mémoire
		return int(_t / 0.8) % maxi(1, teintes.size())

	func _formes() -> void:
		var ha := a + Vector2(0, -100)
		var hb := b + Vector2(0, -100)
		var n := maxi(6, int(a.distance_to(b) / 14.0))
		var fleche := minf(24.0, a.distance_to(b) * 0.08)
		var pts := PackedVector2Array()
		for k in n + 1:
			var f := float(k) / n
			pts.append(ha.lerp(hb, f) + Vector2(0, 4.0 * f * (1.0 - f) * fleche))
		_d_polyline(pts, Color(0.12, 0.11, 0.1, 0.8), 1.2, true)
		var phase := int(_t / 0.8)
		for k in range(1, n):
			var c: Color = teintes[(k + phase) % teintes.size()]
			_d_circle(pts[k] + Vector2(0, 3), 4.5, Color(c.r, c.g, c.b, 0.25))
			_d_circle(pts[k] + Vector2(0, 3), 2.4, c)


## Le sapin de la place, décoré.
class _Sapin extends "res://ville/dessin_fige.gd":
	func _formes() -> void:
		_d_poly(PackedVector2Array([Vector2(-34, 0), Vector2(34, 0), Vector2(30, 10), Vector2(-30, 10)]), Color(0, 0, 0, 0.18))
		_d_rect(Rect2(-6, -16, 12, 16), Color("5a4632"))
		var vert := Color("2f5d3a")
		for k in 4:
			var y := -16.0 - k * 26.0
			var l := 46.0 - k * 9.0
			_d_poly(PackedVector2Array([Vector2(-l, y), Vector2(l, y), Vector2(0, y - 46)]), vert.lightened(0.05 * k))
		var boules := [Color("b8322a"), Color("e2b23a"), Color("4c9fd8"), Color("f1ece0")]
		var r := RandomNumberGenerator.new()
		r.seed = 25
		for k in 24:
			var y := r.randf_range(-118.0, -22.0)
			var l := (46.0 - (-16.0 - y) / 26.0 * 9.0) * (1.0 - fposmod(-16.0 - y, 26.0) / 46.0) * 0.8
			_d_circle(Vector2(r.randf_range(-l, l), y), 2.6, boules[k % 4])
		var etoile := Vector2(0, -144)
		var pts := PackedVector2Array()
		for k in 10:
			var a := -PI / 2 + k * PI / 5
			pts.append(etoile + Vector2(cos(a), sin(a)) * (9.0 if k % 2 == 0 else 4.0))
		_d_poly(pts, Color("f4d35e"))


## Le Père Noël sur la place : manteau rouge, barbe blanche, sa hotte.
class _PereNoel extends "res://ville/dessin_fige.gd":
	func _formes() -> void:
		_d_circle(Vector2(0, 0), 8.0, Color(0, 0, 0, 0.15))
		_d_rect(Rect2(-7, -10, 5, 10), Color("2a2622"))
		_d_rect(Rect2(2, -10, 5, 10), Color("2a2622"))
		_d_poly(PackedVector2Array([Vector2(-11, -10), Vector2(11, -10), Vector2(8, -40), Vector2(-8, -40)]), Color("b8322a"))
		_d_rect(Rect2(-11, -14, 22, 4), Color("f1ece0"))
		_d_rect(Rect2(-9, -25, 18, 3), Color("2a2622"))
		_d_circle(Vector2(0, -46), 7.0, Color("d2a27f"))
		_d_poly(PackedVector2Array([Vector2(-7, -45), Vector2(7, -45), Vector2(0, -33)]), Color("f1ece0"))
		_d_poly(PackedVector2Array([Vector2(-8, -50), Vector2(8, -50), Vector2(10, -60)]), Color("b8322a"))
		_d_circle(Vector2(10, -60), 2.5, Color("f1ece0"))
		_d_circle(Vector2(-15, -30), 9.0, Color("7a5a3a"))         # la hotte


## Un étal de braderie : tréteaux, bâche rayée, marchandises.
class _Etal extends "res://ville/dessin_fige.gd":
	var teinte := Color("b8322a")
	var marchandise := 0

	func _formes() -> void:
		_d_rect(Rect2(-18, -14, 36, 4), Color("8a6a46"))
		_d_line(Vector2(-15, -10), Vector2(-15, 0), Color("5a4632"), 2.0)
		_d_line(Vector2(15, -10), Vector2(15, 0), Color("5a4632"), 2.0)
		for k in 6:
			var base: Color = [Color("c9b994"), Color("6f7478"), Color("8b5a3c")][marchandise]
			var c := base.lerp(Color(0.5, 0.45, 0.4), (k % 3) * 0.2)
			_d_rect(Rect2(-16 + k * 5.5, -19, 4.5, 5), c)
		_d_line(Vector2(-16, -14), Vector2(-16, -34), Color("5a4632"), 1.5)
		_d_line(Vector2(16, -14), Vector2(16, -34), Color("5a4632"), 1.5)
		for k in 5:
			_d_poly(PackedVector2Array([Vector2(-20 + k * 8, -34), Vector2(-12 + k * 8, -34), Vector2(-12 + k * 8, -29), Vector2(-20 + k * 8, -29)]), teinte if k % 2 == 0 else Color("f1ece0"))


## Un panier de muguet sur un tabouret.
class _Muguet extends "res://ville/dessin_fige.gd":
	func _formes() -> void:
		_d_rect(Rect2(-7, -10, 14, 10), Color("8a6a46"))
		_d_poly(PackedVector2Array([Vector2(-9, -10), Vector2(9, -10), Vector2(7, -18), Vector2(-7, -18)]), Color("b8955a"))
		for k in 7:
			var x := -6.0 + k * 2.0
			_d_line(Vector2(x, -18), Vector2(x + 0.5, -25), Color("3d8f6a"), 1.4)
			_d_circle(Vector2(x + 1.0, -24), 1.3, Color("f6f3ea"))


## Le défilé aérien du 14 Juillet : neuf avions en formation, toutes les 25 secondes, qui laissent derrière eux des
## fumées bleu, blanc, rouge, longues et qui se dissipent. Dans le plan, projeté à l'écran (vol à hauteur fixe).
class _Defile extends Node2D:
	const HAUTEUR := 320.0           # pixels au-dessus du sol
	var annee := 1950
	var _tex: Texture2D
	var u0 := 0.0
	var v0 := 0.0
	var u1 := 0.0
	var v1 := 0.0
	var t := 0.0
	var passages := 0
	var _attente := 1.5
	var _pos := 0.0
	var _traces: Array = []          # par avion : [points]

	## 0.10a18 : un point de fumée tous les douze centièmes de seconde (au lieu d'un par image), et chaque fumée
	## tracée d'un seul polygone qui s'élargit et pâlit : neuf appels de dessin au lieu de plus de deux mille, qui
	## faisaient ramer les tablettes à chaque passage de la Patrouille.
	const PAS_FUMEE := 0.12
	var _horloge := 0.0
	var _dernier := -1.0

	func avancer(delta: float) -> void:
		if not is_visible_in_tree():
			return
		_horloge += delta
		if _attente > 0.0:
			_attente -= delta
			if _attente <= 0.0:
				_pos = 0.0
				_traces = []
				for k in 9:
					_traces.append([])
			queue_redraw()
			return
		_pos += delta / 9.0                        # neuf secondes pour traverser
		if _horloge - _dernier >= PAS_FUMEE:
			_dernier = _horloge
			for k in _traces.size():
				_traces[k].append([_avion(k), _horloge])
		for k in _traces.size():
			while not _traces[k].is_empty() and _horloge - _traces[k][0][1] > 4.0:
				_traces[k].pop_front()
		if _pos > 1.35:
			_attente = 25.0
			passages += 1
		queue_redraw()

	## Position à l'écran de l'avion k (en V : le chef devant, quatre de chaque côté).
	func _avion(k: int) -> Vector2:
		var a := Ville.ecran(u0, v0) + Vector2(0, -HAUTEUR)
		var b := Ville.ecran(u1, v1) + Vector2(0, -HAUTEUR)
		var d := (b - a).normalized()
		var n := Vector2(-d.y, d.x)
		var rang := int((k + 1) / 2)
		var cote := 0.0 if k == 0 else (1.0 if k % 2 == 1 else -1.0)
		return a.lerp(b, _pos) - d * 110.0 * rang + n * 100.0 * rang * cote

	func _draw() -> void:
		if _traces.is_empty():
			return
		var couleurs := [Color("f1ece0"), Color("2f5fa8"), Color("c8322a")]
		for k in _traces.size():
			var tr: Array = _traces[k]
			var c: Color = couleurs[[0, 1, 2, 1, 2, 1, 2, 0, 0][k]]
			var pts: Array = tr.duplicate()
			if _attente <= 0.0:
				pts.append([_avion(k), _horloge])        # la fumée part de l'avion
			if pts.size() < 2:
				continue
			var gauche := PackedVector2Array()
			var droite := PackedVector2Array()
			var cg := PackedColorArray()
			var cd := PackedColorArray()
			for i in pts.size():
				var p: Vector2 = pts[i][0]
				var age: float = _horloge - float(pts[i][1])
				var d: Vector2 = (pts[mini(i + 1, pts.size() - 1)][0] - pts[maxi(i - 1, 0)][0]).normalized()
				var n := Vector2(-d.y, d.x) * (8.0 + age * 7.0)          # demi-largeur : 16 px, et elle s'élargit
				var col := Color(c.r, c.g, c.b, clampf(0.75 - age * 0.18, 0.0, 0.75))
				gauche.append(p + n)
				droite.append(p - n)
				cg.append(col)
				cd.append(col)
			droite.reverse()
			cd.reverse()
			gauche.append_array(droite)
			cg.append_array(cd)
			if Geometry2D.triangulate_polygon(gauche).is_empty():
				continue
			draw_polygon(gauche, cg)
		if _attente > 0.0:
			return
		if _tex == null:                           # 0.16a3 : les appareils de l'année, dessinés par GPT
			_tex = load(Meeting.AVIONS2[Meeting.appareil(annee)])
		for k in _traces.size():
			Meeting.dessiner_avion2(self, _tex, _avion(k), Vector2(u1 - u0, v1 - v0), 0.62)


## La bande du carnaval : costumes, parapluies de toutes les couleurs, qui remonte et redescend le front de mer.
class _Bande extends Node2D:
	const COULEURS := [Color("e4572e"), Color("f4d35e"), Color("76b041"), Color("4c9fd8"), Color("b8322a"), Color("7a4b9a"), Color("f1ece0")]
	var u := 0.0
	var v0 := 0.0
	var v1 := 0.0
	var textures: Dictionary = {}
	var tete := 0.0
	var sens := 1.0
	var membres: Array = []          # [sprite, retard, écart, phase]

	func peupler() -> void:
		var r := RandomNumberGenerator.new()
		r.seed = 214
		tete = v0 + 0.5
		for k in 46:
			var sp := Sprite2D.new()
			sp.texture = textures[Pietons.SILHOUETTES[r.randi_range(0, Pietons.SILHOUETTES.size() - 1)]]
			sp.hframes = 8
			sp.vframes = 8
			sp.centered = false
			sp.offset = -Pietons.PIED
			sp.scale = Vector2.ONE * Pietons.ECHELLE
			sp.modulate = COULEURS[r.randi_range(0, COULEURS.size() - 1)].lerp(Color.WHITE, 0.35)      # les costumes
			sp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			add_child(sp)
			var pa := _Parapluie.new()
			pa.couleur = COULEURS[r.randi_range(0, COULEURS.size() - 1)]
			pa.position = Vector2(0, -60)
			pa.visible = r.randf() < 0.55
			sp.add_child(pa)
			membres.append([sp, k * 0.028 + r.randf_range(0.0, 0.02), r.randf_range(-0.06, 0.06), r.randf() * TAU])

	func avancer(delta: float, voir: bool) -> void:
		tete += sens * 0.05 * delta
		if tete > v1 - 0.2:
			sens = -1.0
		elif tete < v0 + 1.6:
			sens = 1.0
		for m in membres:
			var sp: Sprite2D = m[0]
			sp.visible = voir
			var v: float = tete - sens * m[1]
			var saut := absf(sin(Time.get_ticks_msec() / 260.0 + m[3])) * 4.0
			sp.position = Ville.ecran(u + m[2], v) + Vector2(0, -saut)
			sp.frame = (3 if sens > 0 else 7) * 8 + int(Time.get_ticks_msec() / 140.0 + m[3] * 3) % 8


class _Parapluie extends "res://ville/dessin_fige.gd":
	var couleur := Color("e4572e")

	func _formes() -> void:
		_d_line(Vector2(0, 0), Vector2(0, 26), Color("3a332c"), 1.4)
		var pts := PackedVector2Array()
		for k in 9:
			var a := PI + PI * k / 8.0
			pts.append(Vector2(cos(a) * 16, sin(a) * 8))
		_d_poly(pts, couleur)
		_d_polyline(pts, couleur.darkened(0.3), 1.0, true)
