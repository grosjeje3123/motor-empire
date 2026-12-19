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


func _init(ville: Ville) -> void:
	_ville = ville
	_rng.seed = 1957
	avion = _Avion.new()
	avion.visible = false
	ville.add_child(avion)                                    # après les objets : au-dessus de tout
	if ville.ligne_cote < 0:
		return
	var vo := Ville.voie(false, ville.ligne_cote)
	# la mer va de la plage (digue + 0,5) au bord du sol dessiné (0,6 au-delà de la grille) : on reste dedans
	_u_min = Ville.axe_u(ville.ligne_cote) + vo["ecart"] / 2.0 + 1.25
	_u_max = maxf(_u_min + 0.2, Ville.axe_u(ville.gw) + 0.6 - 0.45)
	_v_min = 0.3
	_v_max = Ville.axe_v(ville.gh) - 0.3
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
func regler(saison: String) -> void:
	beau = saison in ["", "printemps", "ete"]
	for b in bateaux:
		if b["genre"] == "voilier":
			b["noeud"].visible = beau
	if not beau and _vol.is_empty():
		avion.visible = false


func avancer(delta: float) -> void:
	_t += delta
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
	if _vol["fin"] <= 0.0:
		_vol = {}
		avion.visible = false
		_attente = _rng.randf_range(40.0, 85.0)


## Un vol : d'un bord de la carte à l'autre, en ligne droite, selon l'un des quatre caps « en diagonale à l'écran ».
func _decoller() -> void:
	var w: float = Ville.axe_u(_ville.gw)
	var h: float = Ville.axe_v(_ville.gh)
	var caps := [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1), Vector2(1, 1).normalized(), Vector2(-1, -1).normalized()]
	var d: Vector2 = caps[_rng.randi_range(0, caps.size() - 1)]
	var centre := Vector2(w * _rng.randf_range(0.25, 0.75), h * _rng.randf_range(0.25, 0.75))
	var demi := 0.75 * (w + h) / 2.0 + 3.0
	_vol = {"p": centre - d * demi, "d": d, "fin": 2.0 * demi}
	avion.cap = d
	avion.queue_redraw()
	avion.position = Ville.ecran(_vol["p"].x, _vol["p"].y)
	avion.visible = true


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
