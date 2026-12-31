# Piétons : petites silhouettes 3D rendues en planches (outils/pietons/rendre_pietons.gd), 8 directions × 8 images
# de marche. Ils marchent sur les trottoirs des rues de la ville, de carrefour en carrefour, tournent au coin
# du pâté de maisons ou traversent la rue, et flânent sur la place du marché, le parvis de la gare et la digue.
# Plus nombreux au centre et au bord de mer. Masqués de loin (trop petits pour être vus).
extends RefCounted

const Ville = preload("res://ville/ville.gd")

const SILHOUETTES := ["homme_gris", "homme_beret", "ouvrier", "femme_rouge", "femme_beige", "femme_verte", "enfant", "homme_brun"]
const PIED := Vector2(32, 86)
const ECHELLE := 0.85                # taille réelle ×1,4 (les voitures sont grossies ×2 pour la lisibilité)
const VITESSE := 0.05                # côtés d'îlot par seconde (environ 1,4 m/s)
const NOMBRE := {"centre": 350, "touristique": 150, "ouvrier": 165, "industriel": 50, "residentiel": 70, "bourgeois": 55}
const ZOOM_MINI := 0.24         # 0.11a4 : 0,16 avant — près de mille passants de quelques pixels, un appel de dessin chacun

var rues := {}                       # quartier -> voies
var en_ville := {}                   # clé de voie -> voie
var par_noeud := {}                  # nœud -> voisins en ville
var gens: Array = []
var rng := RandomNumberGenerator.new()
var textures := {}
var objets: Node2D
var visibles := true
var circulation = null             # jeu/circulation.gd : les voitures et les passants se voient (0.11a5)
var ombre := Callable()            # 0.14a2 : (point du plan) -> 0 à 1, l'ombre portée à cet endroit (ville/ville.gd)
var _engages := {}                 # passants sur la chaussée en ce moment, par case de 0,5 (lu par la circulation)
var economie := false               # un passant sur deux seulement


func _init(rues_par_quartier: Dictionary, objets_ville: Node2D, lieux: Array = [], obstacles: Array = []) -> void:
	rues = rues_par_quartier
	objets = objets_ville
	rng.seed = 1952
	for q in rues:
		for v in rues[q]:
			for p in [[v["a"], v["b"]], [v["b"], v["a"]]]:
				var l: Array = par_noeud.get(p[0], [])
				if not l.has(p[1]):
					l.append(p[1])
				par_noeud[p[0]] = l
	for n in SILHOUETTES:
		textures[n] = load("res://assets/pietons/%s.png" % n)
	for q in NOMBRE:
		if rues.get(q, []).is_empty():
			continue
		for k in NOMBRE[q]:
			_creer(q)
	# flâneurs : place du marché, parvis, digue (marche d'un point à l'autre à l'intérieur du lieu)
	# 0.10a18 : ils contournent ce qui est bâti dans le lieu (la halle de la place du marché, ses arbres, la colonne)
	for r in lieux:
		var obs: Array = obstacles.filter(func(o: Rect2): return o.grow(0.03).intersects(r)).map(func(o: Rect2): return o.grow(0.03))
		for k in int(clampf(r.get_area() * 14.0, 2, 22)):
			_creer_flaneur(r, obs)


## Décalage du trottoir pour une rue (a → b) : côté +1 ou -1 de l'axe de la rue.
static func trottoir(a: Vector2i, b: Vector2i, cote: int) -> Vector2:
	var selon_u := a.y == b.y
	var vo := Ville.voie(selon_u, a.y if selon_u else a.x)
	var d: float = vo["decalage"] + cote * (vo["ecart"] / 2.0 + 0.022)
	if cote * float(vo["decalage"]) > 0.0:
		# 0.10a18 : promenade du bord de mer, côté ville : la chaussée y est décalée, pas le trottoir des îlots
		# (avant, ces passants marchaient à un tiers d'îlot dans les hôtels du front de mer)
		d = cote * (vo["ecart"] / 2.0 + 0.022)
	return Vector2(0, d) if selon_u else Vector2(d, 0)


func _creer(q: String) -> void:
	var l: Array = rues[q]
	var v: Dictionary = l[rng.randi_range(0, l.size() - 1)]
	var a: Vector2i = v["a"]
	var b: Vector2i = v["b"]
	if rng.randf() < 0.5:
		var t := a
		a = b
		b = t
	var cote := 1 if rng.randf() < 0.5 else -1
	var depart := coin(a, _quart(b - a, cote))
	var arrivee := coin(b, _quart(a - b, cote))
	var nom: String = SILHOUETTES[rng.randi_range(0, SILHOUETTES.size() - 1)]
	var sp := Sprite2D.new()
	sp.texture = textures[nom]
	sp.hframes = 8
	sp.vframes = 8
	sp.centered = false
	sp.offset = -PIED
	sp.scale = Vector2.ONE * ECHELLE * rng.randf_range(0.94, 1.06)
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	objets.add_child(sp)
	var p := depart.lerp(arrivee, rng.randf())
	gens.append({"sp": sp, "q": q, "p": p, "cible": arrivee, "a": a, "b": b, "cote": cote,
			"vitesse": VITESSE * rng.randf_range(0.75, 1.2), "pas": rng.randf() * 10.0, "pause": 0.0})
	_poser(gens[-1], (arrivee - depart).normalized())


func _sprite() -> Sprite2D:
	var nom: String = SILHOUETTES[rng.randi_range(0, SILHOUETTES.size() - 1)]
	var sp := Sprite2D.new()
	sp.texture = textures[nom]
	sp.hframes = 8
	sp.vframes = 8
	sp.centered = false
	sp.offset = -PIED
	sp.scale = Vector2.ONE * ECHELLE * rng.randf_range(0.94, 1.06)
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	objets.add_child(sp)
	return sp


## Un point du lieu, hors des obstacles ; avec « depuis », joignable en ligne droite sans en traverser (sinon depuis).
func _point(r: Rect2, obs: Array = [], depuis = null) -> Vector2:
	for essai in 16:
		var p := r.position + Vector2(rng.randf() * r.size.x, rng.randf() * r.size.y)
		var bon := true
		for o: Rect2 in obs:
			if o.has_point(p) or (depuis != null and coupe(depuis, p, o)):
				bon = false
				break
		if bon:
			return p
	return depuis if depuis != null else r.position


## Le segment a → b traverse-t-il le rectangle r ? (Liang-Barsky)
static func coupe(a: Vector2, b: Vector2, r: Rect2) -> bool:
	var t0 := 0.0
	var t1 := 1.0
	var d := b - a
	for k in 4:
		var pk: float = [-d.x, d.x, -d.y, d.y][k]
		var qk: float = [a.x - r.position.x, r.end.x - a.x, a.y - r.position.y, r.end.y - a.y][k]
		if absf(pk) < 1e-9:
			if qk < 0.0:
				return false
		else:
			var t := qk / pk
			if pk < 0.0:
				t0 = maxf(t0, t)
			else:
				t1 = minf(t1, t)
			if t0 > t1:
				return false
	return true


var _evites: Array = []              # 0.17a1 : la place prise en ce moment par la fête foraine


## Les flâneurs contournent ces rectangles (vide : la place est rendue).
func eviter(rects: Array) -> void:
	for g in gens:
		if not g.has("zone"):
			continue
		var z: Rect2 = g["zone"]
		var obs: Array = (g["obs"] as Array).filter(func(o): return not _evites.has(o))
		for o: Rect2 in rects:
			if o.intersects(z):
				obs.append(o)
		g["obs"] = obs
		if obs.any(func(o: Rect2): return o.has_point(g["p"])):
			g["p"] = _point(z, obs)
		g["cible"] = _point(z, obs, g["p"])
	_evites = rects.duplicate()


func _creer_flaneur(r: Rect2, obs: Array = []) -> void:
	var p := _point(r, obs)
	gens.append({"sp": _sprite(), "zone": r, "obs": obs, "p": p, "cible": _point(r, obs, p), "vitesse": VITESSE * rng.randf_range(0.6, 1.0),
			"pas": rng.randf() * 10.0, "pause": rng.randf_range(0.0, 3.0)})
	_poser(gens[-1], Vector2(1, 0))


## Au carrefour b, on choisit la suite : tout droit, tourner au coin (même trottoir) ou traverser.
func _suite(g: Dictionary) -> void:
	var a: Vector2i = g["a"]
	var b: Vector2i = g["b"]
	var voisins: Array = par_noeud.get(b, [])
	var options: Array = []
	for n in voisins:
		if n != a:
			options.append(n)
	if options.is_empty():
		options = [a]
	# préférence pour les rues de son quartier, pour ne pas s'éloigner
	var siennes: Array = []
	for n in options:
		for v in rues.get(g["q"], []):
			if (v["a"] == b and v["b"] == n) or (v["b"] == b and v["a"] == n):
				siennes.append(n)
				break
	if not siennes.is_empty() and rng.randf() < 0.85:
		options = siennes
	# 0.11a5 : on marche de coin de trottoir en coin de trottoir. Avant, le trajet passait par le milieu du carrefour,
	# où l'on faisait même des pauses : les voitures traversaient les passants. Le plus souvent, on reste sur son pâté de
	# maisons ; sinon on traverse une rue (deux au plus), d'un coin à l'autre.
	var ici := _quart(a - b, g["cote"])                 # le coin où l'on arrive
	var suites: Array = []                              # [nœud suivant, côté, traversées]
	for n in options:
		for cote in [-1, 1]:
			var la := _quart(n - b, cote)
			suites.append([n, cote, int(la.x != ici.x) + int(la.y != ici.y)])
	var vise := 0 if rng.randf() < 0.72 else 1
	var bonnes: Array = suites.filter(func(x): return x[2] == vise)
	if bonnes.is_empty():
		bonnes = suites.filter(func(x): return x[2] <= 1)
	if bonnes.is_empty():
		bonnes = suites
	var choix: Array = bonnes[rng.randi_range(0, bonnes.size() - 1)]
	var c: Vector2i = choix[0]
	var fin := _quart(c - b, choix[1])
	var etapes: Array = []                              # [point, on traverse une rue pour y aller ?]
	if fin.x != ici.x and fin.y != ici.y:
		ici = Vector2i(fin.x, ici.y) if rng.randf() < 0.5 else Vector2i(ici.x, fin.y)
		etapes.append([coin(b, ici), true])
	if fin != ici:
		etapes.append([coin(b, fin), true])
	g["a"] = b
	g["b"] = c
	g["cote"] = choix[1]
	g["cible"] = coin(c, _quart(b - c, choix[1]))
	g["etapes"] = etapes
	if rng.randf() < 0.15:
		g["pause"] = rng.randf_range(1.0, 4.0)        # on s'arrête un instant au coin (vitrine, conversation)


## Signale aux voitures un passant sur la chaussée : où il est, et où il sera dans un instant.
func _signaler(p: Vector2, d: Vector2) -> void:
	for q in ([p] if d == Vector2.ZERO else [p, p + d * 0.05]):
		var cle := Vector2i(floori(q.x / 0.5), floori(q.y / 0.5))
		if not _engages.has(cle):
			_engages[cle] = PackedVector2Array()
		_engages[cle].append(q)


## Le quart d'un carrefour où l'on se trouve, venant ou partant dans la direction d (du nœud vers la rue), côté « cote ».
static func _quart(d: Vector2i, cote: int) -> Vector2i:
	return Vector2i(signi(d.x), cote) if d.y == 0 else Vector2i(cote, signi(d.y))


## Le coin de trottoir d'un carrefour, dans ce quart.
static func coin(n: Vector2i, quart: Vector2i) -> Vector2:
	return Ville.noeud(n) + trottoir(n, n + Vector2i(1, 0), quart.y) + trottoir(n, n + Vector2i(0, 1), quart.x)



## Mode économie : un passant sur deux disparaît (ni dessiné ni animé).
func economiser(oui: bool) -> void:
	if oui == economie:
		return
	economie = oui
	_montrer()


func _montrer() -> void:
	for i in gens.size():
		gens[i]["sp"].visible = visibles and not (economie and i % 2 == 1)


## 0.10a18 : avec « vu » (le rectangle visible, en pixels de la ville), un passant hors de l'écran n'avance qu'une
## image sur huit, du temps écoulé depuis sa dernière mise à jour ; à l'écran, à chaque image.
var _horloge := 0.0
var _tour := 0
var _hors := PackedByteArray()


const DEMI_CADENCE := 0.45           # sous ce zoom, les passants avancent une image sur deux

func avancer(delta: float, zoom: float, vu := Rect2()) -> void:
	if not _a_basculer.is_empty():                 # la pluie arrive ou s'en va : les parapluies suivent en cinq secondes
		for k in mini(maxi(1, int(ceil(parapluies.size() * delta / 5.0))), _a_basculer.size()):
			_a_basculer.pop_back().visible = abrites
	var voir := zoom >= ZOOM_MINI
	if voir != visibles:
		visibles = voir
		_montrer()
	_engages.clear()
	if not voir:
		return
	_horloge += delta
	_tour += 1
	if _hors.size() != gens.size():
		_hors.resize(gens.size())
		_hors.fill(0)
	var tout := vu.size == Vector2.ZERO
	for i in gens.size():
		if economie and i % 2 == 1:
			continue
		if _hors[i] == 1 and (i + _tour) % 8 != 0:
			continue
		var g: Dictionary = gens[i]
		# 0.16a1 : à moyenne distance, un passant fait six pixels : un sur deux avance à chaque image. Celui qui traverse
		# reste signalé aux voitures.
		if zoom < DEMI_CADENCE and not tout and (i + _tour) % 2 == 1 and _hors[i] == 0:
			if g.get("engage", false):
				_signaler(g["p"], g.get("vers", Vector2.ZERO))
			continue
		if not tout:
			_hors[i] = 0 if vu.has_point((g["sp"] as Sprite2D).position) else 1
		var dt: float = _horloge - float(g.get("maj", _horloge - delta))
		g["maj"] = _horloge
		if g["pause"] > 0.0:
			g["pause"] -= dt
			var sp: Sprite2D = g["sp"]
			sp.frame = (sp.frame / 8) * 8         # immobile : image de repos
			continue
		var etapes: Array = g.get("etapes", [])
		var p: Vector2 = g["p"]
		var but: Vector2 = etapes[0][0] if not etapes.is_empty() else g["cible"]
		var dv := but - p
		var pas: float = g["vitesse"] * dt
		if circulation != null and circulation.passage != null and circulation.passage.ferme:
			var dl: Vector2 = circulation.passage.lieu - p
			if absf(dl.x) < 0.35 and absf(dv.y) > absf(dv.x) and signf(dl.y) == signf(dv.y) and absf(dl.y) > 0.09 and absf(dl.y) < 0.17:
				(g["sp"] as Sprite2D).frame = ((g["sp"] as Sprite2D).frame / 8) * 8      # le train passe : on attend
				continue
		if not etapes.is_empty() and etapes[0][1]:
			# au bord du trottoir : on laisse passer les voitures, quatre secondes au plus ; ensuite elles s'arrêtent
			if not g.get("engage", false) and circulation != null and not circulation.fermes.is_empty() and circulation.fermes.has(g["a"]):
				(g["sp"] as Sprite2D).frame = ((g["sp"] as Sprite2D).frame / 8) * 8      # 0.16a3 : on ne traverse pas devant le Tour
				continue
			if not g.get("engage", false):
				g["attend"] = g.get("attend", 0.0) + dt
				if circulation != null and g["attend"] < 4.0 and not circulation.voie_libre(p, but):
					(g["sp"] as Sprite2D).frame = ((g["sp"] as Sprite2D).frame / 8) * 8
					continue
				g["engage"] = true
				g["attend"] = 0.0
			elif circulation != null and g["attend"] < 3.0 and circulation.voiture_devant(p, dv.normalized()):
				g["attend"] += dt                         # une voiture passe juste devant : on la laisse filer
				(g["sp"] as Sprite2D).frame = ((g["sp"] as Sprite2D).frame / 8) * 8
				_signaler(p, Vector2.ZERO)
				continue
			pas *= 1.7                                    # on presse le pas sur la chaussée
		if dv.length() <= pas:
			p = but
			if not etapes.is_empty():
				etapes.pop_front()
				g["engage"] = false
			elif g.has("zone"):
				g["cible"] = _point(g["zone"], g["obs"], p)
				if rng.randf() < 0.5 or g["cible"] == p:
					g["pause"] = rng.randf_range(1.0, 6.0)
			else:
				_suite(g)
		else:
			p += dv.normalized() * pas
		g["p"] = p
		g["pas"] += pas
		_poser(g, dv.normalized())
		if g.get("engage", false):
			g["vers"] = dv.normalized()
			_signaler(p, dv.normalized())


func _poser(g: Dictionary, dir: Vector2) -> void:
	var sp: Sprite2D = g["sp"]
	var p: Vector2 = g["p"]
	sp.position = Ville.ecran(p.x, p.y)
	if ombre.is_valid():               # 0.14a2 : le passant s'assombrit à l'ombre
		var o: float = ombre.call(p)
		if absf(o - g.get("ombre", 0.0)) > 0.02:
			g["ombre"] = o
			var c := 1.0 - 0.30 * o
			sp.modulate = Color(c, c, minf(1.0, c + 0.03 * o), sp.modulate.a)
	if dir != Vector2.ZERO:
		g["d"] = posmod(int(round(atan2(dir.y, dir.x) / (PI / 4.0))), 8)
	var image := int(g["pas"] / 0.022) % 8
	sp.frame = int(g.get("d", 0)) * 8 + image


# ----------------------------------------------------------------------------- parapluies (0.9a5)
const TEINTES_PARAPLUIE := [Color("23252b"), Color("1f2f4d"), Color("5a1f2b"), Color("21402f"), Color("4a3a28")]
var parapluies: Array = []           # un dessin par passant abrité, enfant du sien : il le suit tout seul
var abrites := false
var _a_basculer: Array = []
var _tex_parapluies: Array = []


## Ouvre ou ferme les parapluies (il pleut : l'automne). Sept passants sur dix en ont un ; les enfants marchent sous
## celui des grands. Les dessins sont faits à la première pluie.
func abriter(oui: bool) -> void:
	if oui == abrites:
		return
	abrites = oui
	if oui and parapluies.is_empty():
		for c in TEINTES_PARAPLUIE:
			_tex_parapluies.append(_dessin_parapluie(c))
		var r := RandomNumberGenerator.new()
		r.seed = 1956
		for g in gens:
			var sp: Sprite2D = g["sp"]
			var enfant: bool = sp.texture == textures["enfant"]
			if enfant or r.randf() > 0.7:
				continue
			var pa := Sprite2D.new()
			pa.texture = _tex_parapluies[r.randi_range(0, _tex_parapluies.size() - 1)]
			pa.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			pa.position = Vector2(r.randf_range(-2.0, 2.0), -57.0)      # au-dessus de la tête (le pied est l'origine)
			sp.add_child(pa)
			parapluies.append(pa)
			pa.visible = false
	_a_basculer = parapluies.duplicate()           # ils s'ouvrent et se ferment l'un après l'autre (ordre de création : déjà mêlé)


## Un parapluie vu d'en haut et de trois quarts : la toile en dôme, son dessous plus sombre, le manche.
static func _dessin_parapluie(teinte: Color) -> ImageTexture:
	var w := 48
	var h := 40
	var img := Image.create(w, h, true, Image.FORMAT_RGBA8)
	var centre := Vector2(24.0, 16.0)
	for y in h:
		for x in w:
			var somme := Color(0, 0, 0, 0)
			var poids := 0.0
			for sy in 3:
				for sx in 3:
					var p := Vector2(x + (sx + 0.5) / 3.0, y + (sy + 0.5) / 3.0) - centre
					var c := Color(0, 0, 0, 0)
					if absf(p.x) < 0.8 and p.y > 0.0 and p.y < 21.0:
						c = Color(0.22, 0.16, 0.11, 1.0)                 # le manche
					if p.y <= 0.0 and (p.x * p.x) / (21.0 * 21.0) + (p.y * p.y) / (13.0 * 13.0) <= 1.0:
						var jour := clampf(0.92 - 0.25 * (p.x / 21.0) + 0.3 * (-p.y / 13.0), 0.6, 1.25)
						c = Color(teinte.r * jour, teinte.g * jour, teinte.b * jour, 1.0)     # la toile, plus claire en haut à gauche
					elif p.y > 0.0 and (p.x * p.x) / (21.0 * 21.0) + (p.y * p.y) / (4.5 * 4.5) <= 1.0:
						c = Color(teinte.r * 0.5, teinte.g * 0.5, teinte.b * 0.5, 1.0)       # le dessous
					somme += Color(c.r * c.a, c.g * c.a, c.b * c.a, c.a)
					poids += 1.0
			var a := somme.a / poids
			if a > 0.0:
				img.set_pixel(x, y, Color(somme.r / poids / a, somme.g / poids / a, somme.b / poids / a, a))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)
