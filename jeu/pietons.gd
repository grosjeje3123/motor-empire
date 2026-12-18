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
const ZOOM_MINI := 0.16

var rues := {}                       # quartier -> voies
var en_ville := {}                   # clé de voie -> voie
var par_noeud := {}                  # nœud -> voisins en ville
var gens: Array = []
var rng := RandomNumberGenerator.new()
var textures := {}
var objets: Node2D
var visibles := true


func _init(rues_par_quartier: Dictionary, objets_ville: Node2D, lieux: Array = []) -> void:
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
	for r in lieux:
		for k in int(clampf(r.get_area() * 14.0, 2, 22)):
			_creer_flaneur(r)


## Décalage du trottoir pour une rue (a → b) : côté +1 ou -1 de l'axe de la rue.
static func trottoir(a: Vector2i, b: Vector2i, cote: int) -> Vector2:
	var selon_u := a.y == b.y
	var vo := Ville.voie(selon_u, a.y if selon_u else a.x)
	var d: float = vo["decalage"] + cote * (vo["ecart"] / 2.0 + 0.022)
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
	var depart := Ville.noeud(a) + trottoir(a, b, cote)
	var arrivee := Ville.noeud(b) + trottoir(a, b, cote)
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


func _point(r: Rect2) -> Vector2:
	return r.position + Vector2(rng.randf() * r.size.x, rng.randf() * r.size.y)


func _creer_flaneur(r: Rect2) -> void:
	var p := _point(r)
	gens.append({"sp": _sprite(), "zone": r, "p": p, "cible": _point(r), "vitesse": VITESSE * rng.randf_range(0.6, 1.0),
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
	var c: Vector2i = options[rng.randi_range(0, options.size() - 1)]
	var cote: int = g["cote"]
	var d_in := Vector2(b - a)
	var d_out := Vector2(c - b)
	if d_in.dot(d_out) < -0.5:
		cote = -cote                                  # demi-tour : on repart en face
	elif absf(d_in.cross(d_out)) > 0.5:
		# tourner : rester sur le même pâté de maisons (coin du quadrant où l'on se trouve), parfois traverser
		var perp := Vector2(0, cote) if a.y == b.y else Vector2(cote, 0)
		var quadrant := -d_in + perp
		var cote_sortie := int(signf(quadrant.y if b.y == c.y else quadrant.x))
		cote = cote_sortie if rng.randf() < 0.75 else -cote_sortie
	elif rng.randf() < 0.2:
		cote = -cote                                  # traverser la rue au passage piéton
	g["a"] = b
	g["b"] = c
	g["cote"] = cote
	g["cible"] = Ville.noeud(c) + trottoir(b, c, cote)
	g["coin"] = Ville.noeud(b) + trottoir(b, c, cote)
	if rng.randf() < 0.15:
		g["pause"] = rng.randf_range(1.0, 4.0)        # on s'arrête un instant (vitrine, conversation)


func avancer(delta: float, zoom: float) -> void:
	var voir := zoom >= ZOOM_MINI
	if voir != visibles:
		visibles = voir
		for g in gens:
			g["sp"].visible = voir
	if not voir:
		return
	for g in gens:
		if g["pause"] > 0.0:
			g["pause"] -= delta
			var sp: Sprite2D = g["sp"]
			sp.frame = (sp.frame / 8) * 8         # immobile : image de repos
			continue
		var but: Vector2 = g["coin"] if g.has("coin") else g["cible"]
		var p: Vector2 = g["p"]
		var dv := but - p
		var pas: float = g["vitesse"] * delta
		if dv.length() <= pas:
			p = but
			if g.has("coin"):
				g.erase("coin")
			elif g.has("zone"):
				g["cible"] = _point(g["zone"])
				if rng.randf() < 0.5:
					g["pause"] = rng.randf_range(1.0, 6.0)
			else:
				_suite(g)
		else:
			p += dv.normalized() * pas
		g["p"] = p
		g["pas"] += pas
		_poser(g, dv.normalized())


func _poser(g: Dictionary, dir: Vector2) -> void:
	var sp: Sprite2D = g["sp"]
	var p: Vector2 = g["p"]
	sp.position = Ville.ecran(p.x, p.y)
	if dir != Vector2.ZERO:
		g["d"] = posmod(int(round(atan2(dir.y, dir.x) / (PI / 4.0))), 8)
	var image := int(g["pas"] / 0.022) % 8
	sp.frame = int(g.get("d", 0)) * 8 + image
