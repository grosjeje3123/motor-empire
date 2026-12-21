# La plage en été (0.9a5) : serviettes sur le sable, quelques baigneurs allongés dessus, des parasols rayés, et des
# nageurs dans l'eau près du bord, qui montent et descendent avec la vague. Le long des tronçons de digue de la ville.
# Dessinés en vecteurs. Posés une fois (rien n'est tiré au hasard à l'exécution) ; visibles en été seulement, en fondu.
extends RefCounted

const Ville = preload("res://ville/ville.gd")
const ZOOM_MINI := 0.2

var sable: Node2D                    # serviettes et corps, à plat dans le plan de la ville
var debout: Node2D                   # parasols et nageurs, à l'écran
var serviettes := 0
var parasols := 0
var nageurs := 0
var ouverte := false
var foule := false                   # 0.9a6 : depuis la troisième semaine de congés payés (été 1956), deux fois plus de monde
var en_plus := 0                     # serviettes de la foule
var _fondu: Tween


func _init(ville: Ville) -> void:
	sable = _Sable.new()
	debout = _Debout.new()
	if ville.ligne_cote < 0 or ville.digues.is_empty():
		return
	var vo := Ville.voie(false, ville.ligne_cote)
	var digue: float = Ville.axe_u(ville.ligne_cote) + vo["ecart"] / 2.0
	var r := RandomNumberGenerator.new()
	r.seed = 1958
	var couleurs := [Color("c8452f"), Color("2f6fa8"), Color("e2b23a"), Color("3d8f6a"), Color("d97a3a"), Color("f1ece0")]
	for d in ville.digues:
		var v: float = d.position.y + 0.05
		while v < d.end.y - 0.05:
			# le sable sec va de la digue à 0,42 au-delà ; l'eau commence à 0,5
			var p := Vector2(digue + r.randf_range(0.07, 0.36), v)
			var long: bool = r.randf() < 0.5                     # serviette posée le long de la mer, ou face à elle
			var c: Color = couleurs[r.randi_range(0, couleurs.size() - 1)]
			sable.objets.append({"p": p, "long": long, "c": c, "raye": r.randf() < 0.5, "corps": r.randf() < 0.6, "peau": Color(0.86, 0.66, 0.5).lerp(Color(0.7, 0.48, 0.34), r.randf())})
			serviettes += 1
			if r.randf() < 0.3:
				debout.parasols.append({"p": p + Vector2(r.randf_range(-0.03, 0.03), 0.05), "c": couleurs[r.randi_range(0, 4)]})
				parasols += 1
			if r.randf() < 0.45:
				debout.nageurs.append({"p": Vector2(digue + 0.5 + r.randf_range(0.05, 0.42), v + r.randf_range(-0.05, 0.05)), "phase": r.randf() * TAU,
						"peau": Color(0.86, 0.66, 0.5).lerp(Color(0.7, 0.48, 0.34), r.randf()), "bonnet": couleurs[r.randi_range(0, 5)] if r.randf() < 0.4 else Color(0, 0, 0, 0)})
				nageurs += 1
			v += r.randf_range(0.07, 0.16)
	# la foule de 1956 : une seconde volée de serviettes, de parasols et de nageurs, tirée à part (la plage
	# d'avant garde exactement son dessin)
	var r2 := RandomNumberGenerator.new()
	r2.seed = 1956
	for d in ville.digues:
		var v: float = d.position.y + 0.08
		while v < d.end.y - 0.05:
			var p := Vector2(digue + r2.randf_range(0.06, 0.38), v)
			var c: Color = couleurs[r2.randi_range(0, couleurs.size() - 1)]
			sable.objets.append({"p": p, "long": r2.randf() < 0.5, "c": c, "raye": r2.randf() < 0.5, "corps": r2.randf() < 0.75, "foule": true,
					"peau": Color(0.86, 0.66, 0.5).lerp(Color(0.7, 0.48, 0.34), r2.randf())})
			en_plus += 1
			if r2.randf() < 0.3:
				debout.parasols.append({"p": p + Vector2(r2.randf_range(-0.03, 0.03), 0.05), "c": couleurs[r2.randi_range(0, 4)], "foule": true})
			if r2.randf() < 0.6:
				debout.nageurs.append({"p": Vector2(digue + 0.5 + r2.randf_range(0.04, 0.5), v + r2.randf_range(-0.05, 0.05)), "phase": r2.randf() * TAU, "foule": true,
						"peau": Color(0.86, 0.66, 0.5).lerp(Color(0.7, 0.48, 0.34), r2.randf()), "bonnet": couleurs[r2.randi_range(0, 5)] if r2.randf() < 0.4 else Color(0, 0, 0, 0)})
			v += r2.randf_range(0.07, 0.15)
	for n in [sable, debout]:
		n.visible = false
		n.modulate = Color(1, 1, 1, 0)
		ville.add_child(n)
		ville.move_child(n, ville.objets.get_index())            # sur le sol, sous les objets
	sable.transform = ville.sol.transform


func regler(saison: String, hote: Node, bondee := false) -> void:
	if bondee != foule:
		foule = bondee
		sable.foule = bondee
		debout.foule = bondee
		sable.redessiner()
		debout.redessiner()
	var oui := saison == "ete"
	if oui == ouverte or serviettes == 0:
		return
	ouverte = oui
	if _fondu != null and _fondu.is_valid():
		_fondu.kill()
	_fondu = hote.create_tween()
	_fondu.set_parallel(true)
	for n in [sable, debout]:
		if oui:
			n.visible = true
		_fondu.tween_property(n, "modulate:a", 1.0 if oui else 0.0, 7.0)
	if not oui:
		_fondu.chain().tween_callback(func(): sable.visible = false; debout.visible = false)


## De près seulement. 0.10a18 : les nageurs flottent dans le shader des parasols et nageurs (un seul maillage, tracé
## d'un coup) ; avant, toute la plage était redessinée forme par forme à chaque image.
func avancer(_delta: float, zoom: float) -> void:
	if not debout.visible:
		return
	var voir := zoom >= ZOOM_MINI
	sable.visible = voir
	debout.self_modulate.a = 1.0 if voir else 0.0


class _Sable extends "res://ville/dessin_fige.gd":
	var objets: Array = []
	var foule := false

	func _formes() -> void:
		for o in objets:
			if o.has("foule") and not foule:
				continue
			var p: Vector2 = o["p"]
			var demi := Vector2(0.046, 0.024) if o["long"] else Vector2(0.024, 0.046)       # 1,8 m × 0,9 m, grossi comme les passants
			var axe := Vector2(0, 1) if o["long"] else Vector2(1, 0)
			if o["long"]:
				demi = Vector2(0.024, 0.046)
			else:
				demi = Vector2(0.046, 0.024)
			_d_rect(Rect2(p - demi, demi * 2.0), o["c"])
			if o["raye"]:
				for k in [-0.5, 0.0, 0.5]:
					var m: Vector2 = p + axe * k * (0.046 * 1.3)
					var bande := Vector2(demi.x, 0.006) if o["long"] else Vector2(0.006, demi.y)
					_d_rect(Rect2(m - bande, bande * 2.0), Color(1, 1, 1, 0.7))
			if o["corps"]:
				var peau: Color = o["peau"]
				for k in 5:                                     # un corps allongé : cinq ronds, la tête au bout
					_d_circle(p + axe * (k - 2.2) * 0.015, 0.0115 if k > 0 else 0.009, peau)
				_d_circle(p + axe * 0.003, 0.0125, Color(o["c"]).lerp(Color("2b4f73"), 0.7))      # le maillot


class _Debout extends "res://ville/dessin_fige.gd":
	const HAUT := 685.0 * 0.6
	const SHADER := """
shader_type canvas_item;
void vertex() {
	if (UV.y > 0.5) {
		VERTEX.y += sin(TIME * 1.6 + UV.x) * 1.6;     // les nageurs montent et descendent avec la houle
	}
}
"""
	var parasols: Array = []
	var nageurs: Array = []
	var t := 0.0
	var foule := false

	func _ready() -> void:
		var m := ShaderMaterial.new()
		m.shader = Shader.new()
		m.shader.code = SHADER
		material = m

	static func _e(u: float, v: float) -> Vector2:
		return Vector2((u - v) * 685.0 / 2.0, (u + v) * 685.0 * 0.63 / 2.0)

	func _formes() -> void:
		for n in nageurs:
			if n.has("foule") and not foule:
				continue
			var c: Vector2 = _e(n["p"].x, n["p"].y)
			uv_courant = Vector2(n["phase"], 1.0)                 # le shader le fait flotter
			_d_arc(c + Vector2(0, 3), 9.0, 0.2, PI - 0.2, 10, Color(1, 1, 1, 0.45), 1.5, true)     # le remous
			_d_circle(c + Vector2(0, 2.5), 5.2, n["peau"].darkened(0.12))                       # les épaules
			_d_circle(c + Vector2(0, -3.0), 4.0, n["peau"])                                      # la tête
			if n["bonnet"].a > 0.0:
				_d_arc(c + Vector2(0, -3.6), 3.4, PI, TAU, 8, n["bonnet"], 2.6, true)
		uv_courant = Vector2.ZERO
		for pa in parasols:
			if pa.has("foule") and not foule:
				continue
			var pied: Vector2 = _e(pa["p"].x, pa["p"].y)
			var haut := pied + Vector2(0, -0.1 * HAUT)
			var rayon := 0.062
			var ombre := PackedVector2Array()
			var bord: Array = []
			for k in 16:
				var a := TAU * k / 16.0
				ombre.append(_e(pa["p"].x + 0.03 + rayon * cos(a), pa["p"].y + 0.03 + rayon * sin(a)))
				bord.append(haut + _e(rayon * cos(a), rayon * sin(a)) + Vector2(0, 0.022 * HAUT))
			_d_poly(ombre, Color(0, 0, 0, 0.16))
			_d_line(pied, haut, Color("5a4632"), 2.0, true)
			for k in 16:                                        # la toile : seize quartiers, un sur deux en blanc
				_d_poly(PackedVector2Array([haut, bord[k], bord[(k + 1) % 16]]), pa["c"] if k % 2 == 0 else Color("f6f1e4"))
