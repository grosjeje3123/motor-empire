# La vie au large et dans le ciel (0.9a5) : un chalutier et deux voiliers qui longent la côte, un petit avion de
# tourisme qui traverse le ciel de temps en temps, avec son ombre sur la ville. Dessinés en vecteurs, par projection
# de quelques points en volume : nets à tous les zooms, et tournés du bon côté dans les deux sens.
# Les voiliers et l'avion ne sortent que par beau temps (printemps, été) ; le chalutier travaille toute l'année.
extends RefCounted

const Ville = preload("res://ville/ville.gd")
const HZ := Ville.L * 0.6            # hauteur à l'écran d'une unité du plan

var bateaux: Array = []              # {noeud, u, v, sens, vitesse, genre, phase}
var avion: Node2D
var _ville: Ville
var _rng := RandomNumberGenerator.new()
var _v_min := 0.0
var _v_max := 0.0
var _u_min := 0.0
var _u_max := 0.0
var _attente := 12.0                 # secondes avant le prochain avion
var _vol := {}                       # {p, d, fin} : position, direction et distance restante dans le plan
var beau := true
var _t := 0.0
var vagues: Node2D                   # les vagues qui viennent mourir sur la plage, et le clapot au large
var meeting := false                 # 0.9a6 : meeting aérien (été 1952), les avions passent à trois et bien plus souvent
var ailiers: Array = []              # les deux équipiers de la patrouille
var passages := 0                    # vols terminés, pour les contrôles
var gel := false                     # 0.9a6 : grand froid (hiver 1954), la mer prend au bord


func _init(ville: Ville) -> void:
	_ville = ville
	_rng.seed = 1957
	avion = _Avion.new()
	avion.visible = false
	ville.add_child(avion)                                    # après les objets : au-dessus de tout
	for k in 2:
		var eq := _Avion.new()
		eq.visible = false
		ville.add_child(eq)
		ailiers.append(eq)
	if ville.ligne_cote < 0:
		return
	var vo := Ville.voie(false, ville.ligne_cote)
	# la mer va de la plage (digue + 0,5) au bord du sol dessiné (0,6 au-delà de la grille) : on reste dedans
	_u_min = Ville.axe_u(ville.ligne_cote) + vo["ecart"] / 2.0 + 1.25
	_u_max = maxf(_u_min + 0.2, Ville.axe_u(ville.gw) + 0.6 - 0.45)
	_v_min = 0.3
	_v_max = Ville.axe_v(ville.gh) - 0.3
	vagues = _Vagues.new()
	vagues.rive = Ville.axe_u(ville.ligne_cote) + vo["ecart"] / 2.0 + 0.5
	vagues.large = Ville.axe_u(ville.gw) + 0.6
	vagues.v0 = -0.6
	vagues.v1 = Ville.axe_v(ville.gh) + 0.6
	vagues.transform = ville.sol.transform
	ville.add_child(vagues)
	ville.move_child(vagues, ville.objets.get_index())
	for genre in ["chalutier", "voilier", "voilier"]:
		var b := _Bateau.new()
		b.genre = genre
		b.sens = 1.0 if _rng.randf() < 0.5 else -1.0
		b.coque = [Color("27405e"), Color("7a2e25"), Color("efe9dc")][_rng.randi_range(0, 1)] if genre == "chalutier" else Color("f1ece0")
		ville.add_child(b)
		ville.move_child(b, ville.objets.get_index())            # sur l'eau, sous les objets
		bateaux.append({"noeud": b, "u": _rng.randf_range(_u_min, _u_max), "v": _rng.randf_range(_v_min, _v_max), "genre": genre,
				"vitesse": 0.03 if genre == "chalutier" else _rng.randf_range(0.045, 0.06), "phase": _rng.randf() * TAU})


## Beau temps (printemps, été, ou saisons coupées) : voiliers et avion de sortie.
func regler(saison: String, decors: Array = []) -> void:
	beau = saison in ["", "printemps", "ete"]
	var veut_meeting: bool = decors.has("meeting")
	if veut_meeting and not meeting:
		_attente = minf(_attente, 3.0)                            # la première patrouille arrive tout de suite
	meeting = veut_meeting
	gel = decors.has("grand_froid") and saison == "hiver"
	if vagues != null:
		vagues.houle = 1.0 if beau else 1.7                       # la mer est plus forte à la mauvaise saison
	for b in bateaux:
		if b["genre"] == "voilier":
			b["noeud"].visible = beau
	if not beau and _vol.is_empty():
		avion.visible = false


func avancer(delta: float, zoom: float = 1.0) -> void:
	_t += delta
	if vagues != null:
		vagues.visible = zoom >= 0.1
		vagues.glace = move_toward(vagues.glace, 1.0 if gel else 0.0, delta / 7.0)
		if vagues.visible:
			vagues.t += delta
			vagues.queue_redraw()
	for b in bateaux:
		var n: Node2D = b["noeud"]
		if not n.visible:
			continue
		b["v"] += n.sens * b["vitesse"] * delta
		if b["v"] > _v_max or b["v"] < _v_min:                   # au bout de la carte : il repart, plus au large ou plus près
			b["v"] = clampf(b["v"], _v_min, _v_max)
			n.sens = -n.sens
			b["u"] = _rng.randf_range(_u_min, _u_max)
			n.queue_redraw()
		# il s'efface en approchant du bord, et reparaît en revenant
		n.modulate.a = clampf(minf(b["v"] - _v_min, _v_max - b["v"]) / 0.9, 0.0, 1.0)
		n.position = Ville.ecran(b["u"], b["v"]) + Vector2(0, sin(_t * 1.3 + b["phase"]) * 2.0)
	if _vol.is_empty():
		_attente -= delta
		if _attente <= 0.0 and beau:
			_decoller()
		return
	var pas: float = minf(_vol["fin"], 1.05 * delta)
	_vol["p"] += _vol["d"] * pas
	_vol["fin"] -= pas
	avion.position = Ville.ecran(_vol["p"].x, _vol["p"].y)
	_placer_ailiers()
	if _vol["fin"] <= 0.0:
		_vol = {}
		avion.visible = false
		for eq in ailiers:
			eq.visible = false
		passages += 1
		_attente = _rng.randf_range(4.0, 9.0) if meeting else _rng.randf_range(40.0, 85.0)


## Un vol : d'un bord de la carte à l'autre, en ligne droite, selon l'un des quatre caps « en diagonale à l'écran ».
func _decoller() -> void:
	var w: float = Ville.axe_u(_ville.gw)
	var h: float = Ville.axe_v(_ville.gh)
	var caps := [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1), Vector2(1, 1).normalized(), Vector2(-1, -1).normalized()]
	var d: Vector2 = caps[_rng.randi_range(0, caps.size() - 1)]
	var centre := Vector2(w * _rng.randf_range(0.25, 0.75), h * _rng.randf_range(0.25, 0.75))
	if meeting:                                               # la patrouille passe au-dessus de la ville, pas au large
		centre = Ville.plan(_ville.centre_quartier("centre")) + Vector2(_rng.randf_range(-2.0, 2.0), _rng.randf_range(-2.0, 2.0))
	var demi := 0.75 * (w + h) / 2.0 + 3.0
	_vol = {"p": centre - d * demi, "d": d, "fin": 2.0 * demi}
	avion.cap = d
	avion.queue_redraw()
	avion.position = Ville.ecran(_vol["p"].x, _vol["p"].y)
	avion.visible = true
	_vol["patrouille"] = meeting
	for eq in ailiers:
		eq.cap = d
		eq.queue_redraw()
		eq.visible = meeting
	_placer_ailiers()


## Les deux équipiers volent en flèche derrière le premier avion.
func _placer_ailiers() -> void:
	if _vol.is_empty() or not _vol.get("patrouille", false):
		return
	var d: Vector2 = _vol["d"]
	var travers := Vector2(-d.y, d.x)
	for k in 2:
		var p: Vector2 = _vol["p"] - d * 0.62 + travers * (0.6 if k == 0 else -0.6)
		ailiers[k].position = Ville.ecran(p.x, p.y)


## Point du volume (le long de la route, en travers, en hauteur) → écran, autour de l'origine du nœud.
class _G:
	const HAUT := 685.0 * 0.6            # hauteur à l'écran d'une unité du plan (Ville.L × 0,6)

	static func proj(cap: Vector2, a: float, b: float, z: float) -> Vector2:
		var p := cap * a + Vector2(-cap.y, cap.x) * b
		return Vector2((p.x - p.y) * 685.0 / 2.0, (p.x + p.y) * 685.0 * 0.63 / 2.0) + Vector2(0, -z * HAUT)

	static func poly(cap: Vector2, pts: Array) -> PackedVector2Array:
		var out := PackedVector2Array()
		for q in pts:
			out.append(proj(cap, q[0], q[1], q[2]))
		return out


class _Bateau extends Node2D:
	var genre := "chalutier"
	var sens := 1.0
	var coque := Color("27405e")

	func _boite(cap: Vector2, a0: float, a1: float, b0: float, b1: float, z0: float, z1: float, cote: Color, dessus: Color) -> void:
		var pts := PackedVector2Array()
		for a in [a0, a1]:
			for b in [b0, b1]:
				for z in [z0, z1]:
					pts.append(_G.proj(cap, a, b, z))
		draw_colored_polygon(Geometry2D.convex_hull(pts), cote)
		draw_colored_polygon(_G.poly(cap, [[a0, b0, z1], [a1, b0, z1], [a1, b1, z1], [a0, b1, z1]]), dessus)

	func _draw() -> void:
		var cap := Vector2(0, sens)                # le long de la côte
		var chalutier := genre == "chalutier"
		var lg := 0.34 if chalutier else 0.17      # demi-longueur
		var la := 0.1 if chalutier else 0.05       # demi-largeur
		var franc := 0.06 if chalutier else 0.035  # hauteur du pont au-dessus de l'eau
		# sillage
		draw_colored_polygon(_G.poly(cap, [[-lg, -la * 0.6, 0], [-lg, la * 0.6, 0], [-lg * 2.6, la * 1.9, 0], [-lg * 2.6, -la * 1.9, 0]]), Color(1, 1, 1, 0.2))
		var contour := [[-lg, -la * 0.8], [-lg, la * 0.8], [lg * 0.5, la], [lg, 0.0], [lg * 0.5, -la]]
		var pts := PackedVector2Array()
		var pont := []
		for c in contour:
			pts.append(_G.proj(cap, c[0] * 0.94, c[1] * 0.85, 0.0))
			pts.append(_G.proj(cap, c[0], c[1], franc))
			pont.append([c[0], c[1], franc])
		draw_colored_polygon(Geometry2D.convex_hull(pts), coque)
		draw_colored_polygon(_G.poly(cap, pont), Color("c9b48f") if chalutier else Color("d8c9a6"))
		if chalutier:
			_boite(cap, -0.2, -0.02, -0.055, 0.055, franc, franc + 0.11, Color("e9e4d8"), Color("f6f2e8"))
			_boite(cap, -0.16, -0.12, -0.012, 0.012, franc + 0.11, franc + 0.19, Color("2b2b2b"), Color("444444"))      # cheminée
			draw_line(_G.proj(cap, 0.12, 0, franc), _G.proj(cap, 0.12, 0, franc + 0.3), Color("4a3a28"), 3.0, true)
			draw_line(_G.proj(cap, 0.12, 0, franc + 0.27), _G.proj(cap, -0.02, 0, franc + 0.12), Color("4a3a28"), 2.0, true)     # mât de charge
		else:
			var pied := franc + 0.01
			draw_colored_polygon(_G.poly(cap, [[0.02, 0, pied], [0.02, 0, pied + 0.34], [-0.15, 0, pied + 0.015]]), Color("f4eedd"))     # grand-voile
			draw_colored_polygon(_G.poly(cap, [[0.03, 0, pied + 0.31], [0.16, 0, pied], [0.045, 0, pied + 0.01]]), Color("e8dfc8"))      # foc
			draw_line(_G.proj(cap, 0.02, 0, franc), _G.proj(cap, 0.02, 0, pied + 0.36), Color("4a3a28"), 2.0, true)


class _Avion extends Node2D:
	var cap := Vector2(1, 0)
	const ALTITUDE := 1.5

	func _forme(z: float, fuselage: Color, ailes: Color, derive: Color, ombre: bool) -> void:
		var corps := [[-0.3, -0.012, z], [-0.3, 0.012, z], [0.1, 0.04, z], [0.3, 0.03, z], [0.34, 0.0, z], [0.3, -0.03, z], [0.1, -0.04, z]]
		var aile := [[0.03, -0.4, z], [0.15, -0.4, z], [0.17, 0.0, z], [0.15, 0.4, z], [0.03, 0.4, z], [0.01, 0.0, z]]
		var plan := [[-0.31, -0.14, z], [-0.23, -0.14, z], [-0.22, 0.14, z], [-0.31, 0.14, z]]
		draw_colored_polygon(_G.poly(cap, plan), ailes)
		draw_colored_polygon(_G.poly(cap, aile), ailes)
		draw_colored_polygon(_G.poly(cap, corps), fuselage)
		if not ombre:
			draw_colored_polygon(_G.poly(cap, [[-0.31, 0, z], [-0.2, 0, z], [-0.27, 0, z + 0.1], [-0.32, 0, z + 0.1]]), derive)      # dérive
			draw_colored_polygon(_G.poly(cap, [[0.1, -0.025, z + 0.012], [0.2, -0.022, z + 0.012], [0.2, 0.022, z + 0.012], [0.1, 0.025, z + 0.012]]), Color("7f97a6"))   # verrière
			draw_colored_polygon(_G.poly(cap, [[0.03, -0.4, z], [0.15, -0.4, z], [0.15, -0.33, z], [0.03, -0.33, z]]), derive)     # saumons d'aile
			draw_colored_polygon(_G.poly(cap, [[0.03, 0.33, z], [0.15, 0.33, z], [0.15, 0.4, z], [0.03, 0.4, z]]), derive)

	func _draw() -> void:
		_forme(0.0, Color(0, 0, 0, 0.2), Color(0, 0, 0, 0.2), Color(0, 0, 0, 0.2), true)
		_forme(ALTITUDE, Color("e6e0d2"), Color("d3ccbb"), Color("a33a2a"), false)


## La mer bouge : des vagues parallèles à la plage avancent vers le sable, blanchissent et meurent sur la rive ; au
## large, de petites crêtes paraissent et s'effacent. Dans le plan de la ville (même transformation que le sol).
class _Vagues extends Node2D:
	var rive := 0.0                  # où l'eau commence (u)
	var large := 0.0                 # bord de la mer dessinée (u)
	var v0 := 0.0
	var v1 := 0.0
	var t := 0.0
	var houle := 1.0
	var glace := 0.0                 # 0 à 1 : la banquise du bord (grand froid)
	var _cretes: Array = []          # [u, v, longueur, phase]

	func _ready() -> void:
		var r := RandomNumberGenerator.new()
		r.seed = 1959
		for k in 130:
			_cretes.append([r.randf_range(rive + 0.55, large - 0.1), r.randf_range(v0, v1), r.randf_range(0.08, 0.2), r.randf() * TAU])

	func _draw() -> void:
		# les rouleaux : quatre vagues décalées, chacune part de 0,95 au large et vient mourir sur la rive en neuf secondes
		for k in 4:
			var a := fposmod(t / 9.0 * (0.8 + 0.2 * houle) + k / 4.0, 1.0)
			var du := 0.95 * (1.0 - a) * (1.0 - a) * 0.6 + 0.95 * (1.0 - a) * 0.4      # elle ralentit en arrivant
			var force := smoothstep(0.0, 0.25, a) * (1.0 - smoothstep(0.9, 1.0, a)) * (0.35 + 0.55 * a)
			var pts := PackedVector2Array()
			var v := v0
			while v <= v1:
				pts.append(Vector2(rive + du + 0.035 * houle * sin(v * 2.3 + k * 1.7 + t * 0.4), v))
				v += 0.25
			draw_polyline(pts, Color(1, 1, 1, minf(0.75, force * (0.7 + 0.3 * houle)) * (1.0 - glace)), 0.012 + 0.014 * a, true)
		if glace > 0.0:                  # la mer prise au bord : une banquise au contour déchiqueté, des glaçons devant
			var banc := PackedVector2Array()
			var w := v0
			while w <= v1:
				banc.append(Vector2(rive + 0.2 + 0.05 * sin(w * 3.1) + 0.03 * sin(w * 7.7 + 1.0), w))
				w += 0.12
			banc.append(Vector2(rive - 0.06, v1))
			banc.append(Vector2(rive - 0.06, v0))
			draw_colored_polygon(banc, Color(0.9, 0.94, 0.98, 0.88 * glace))
			for c in _cretes:
				if c[0] < rive + 0.75:
					var g := Vector2(rive + 0.26 + (c[0] - rive - 0.55) * 1.2, c[1])
					var cote: float = 0.03 + c[2] * 0.2
					draw_colored_polygon(PackedVector2Array([g, g + Vector2(cote, cote * 0.3), g + Vector2(cote * 0.8, cote * 1.3), g + Vector2(-cote * 0.2, cote)]), Color(0.92, 0.95, 0.99, 0.8 * glace))
		# l'écume qui va et vient sur le sable mouillé
		var bord := PackedVector2Array()
		var v := v0
		while v <= v1:
			bord.append(Vector2(rive - 0.03 + 0.03 * sin(t * 0.7 + v * 1.1) + 0.012 * sin(v * 5.0 + t * 1.3), v))
			v += 0.2
		draw_polyline(bord, Color(1, 1, 1, 0.55 * (1.0 - glace)), 0.016, true)
		# le clapot au large
		for c in _cretes:
			var f: float = maxf(0.0, sin(t * 0.8 * houle + c[3]))
			if f > 0.05:
				var u: float = c[0] - 0.04 * fposmod(t * 0.1 + c[3], 1.0)
				draw_line(Vector2(u, c[1]), Vector2(u + 0.01, c[1] + c[2]), Color(1, 1, 1, 0.3 * f * minf(1.3, houle)), 0.009, true)
