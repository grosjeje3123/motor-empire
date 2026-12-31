# 0.18a2 : les péniches d'une ville de rivière. Deux descendent le courant au pas, l'une loin derrière l'autre, deux autres
# sont amarrées au quai. Dessins : outils/peniche. Elles passent SOUS les ponts : le sol est une seule image, posée dessous, alors c'est la
# péniche qui s'efface là où un tablier la couvre (SOUS_LES_PONTS).
extends RefCounted

const Ville = preload("res://ville/ville.gd")
const PX := 26.0
const TAILLE := 1.05                     # les autos sont grossies de 1,42 ; une péniche à cette échelle boucherait la rivière
const LONG := 38.5 * TAILLE / Ville.BLOC_M        # sa longueur, en îlots
const SOUS_LES_PONTS := """
shader_type canvas_item;
uniform vec2 place;
uniform float echelle = 1.0;
uniform vec4 ponts[12];
uniform int combien = 0;
uniform vec2 largeur_hauteur;
varying vec2 monde;
void vertex() { monde = VERTEX * echelle + place; }
void fragment() {
	float u = monde.x / largeur_hauteur.x + monde.y / largeur_hauteur.y;
	for (int k = 0; k < combien; k++) {
		if (abs(u - ponts[k].x) < ponts[k].y) { discard; }
	}
}
"""

var bateaux: Array = []          # {sp, u, voie (écart au milieu), sens (0 : à quai), vitesse, phase}
var ponts: Array = []            # [u, demi-largeur]
var _ville: Ville
var _pts := PackedVector2Array()
var _mat: ShaderMaterial
var _t := 0.0
var _u0 := 0.0
var _u1 := 0.0


func _init(ville: Ville) -> void:
	_ville = ville
	var eau: Array = ville.carte.get("eau", []).filter(func(e): return e["type"] != "mer")
	if eau.is_empty():
		return
	_pts = ville.sol.cours(eau[0]["trace"])
	_u0 = _pts[0].x + 0.4
	_u1 = _pts[_pts.size() - 1].x - 0.4
	_relever_ponts(floori(float(eau[0]["trace"][0][1])))
	var sh := Shader.new()
	sh.code = SOUS_LES_PONTS
	_mat = ShaderMaterial.new()
	_mat.shader = sh
	_mat.set_shader_parameter("largeur_hauteur", Vector2(Ville.L, Ville.L * Ville.K))
	_mat.set_shader_parameter("combien", mini(ponts.size(), 12))
	var l := []
	for k in 12:
		l.append(Vector4(ponts[k][0], ponts[k][1], 0, 0) if k < ponts.size() else Vector4.ZERO)
	_mat.set_shader_parameter("ponts", l)
	var r := RandomNumberGenerator.new()
	r.seed = 1958 + int(ville.carte.get("graine", 0))
	var noms := ["charbon", "ecoutilles"]
	# à quai : au milieu des plus longs quais de la rive du fond, entre deux ponts
	var places: Array = []
	for q in ville.quais:
		if q[0] > 0:
			continue
		var u: float = Ville.bloc_u(q[1]) + LONG / 2.0
		while u < Ville.fin_u(q[1], q[2] - q[1]) - LONG / 2.0:
			if ponts.all(func(p): return absf(p[0] - u) > LONG / 2.0 + p[1] + 0.12):
				places.append(u)
			u += 0.25
	for k in 2:
		if places.is_empty():
			break
		var u: float = places[int((k + 0.5) * places.size() / 2.0)]
		_ajouter(noms[k], u, -0.175, 0, r)
	for k in 2:
		_ajouter(noms[1 - k], lerpf(_u0, _u1, 0.25 + 0.5 * k), 0.07, 1, r)
	avancer(0.0)


## Là où une rue, une route ou la voie ferrée passe l'eau.
func _relever_ponts(j: int) -> void:
	for v in _ville.voies:
		var a: Vector2i = v["a"]
		var b: Vector2i = v["b"]
		if a.x == b.x and mini(a.y, b.y) == j:
			var vo := Ville.voie(false, a.x)
			ponts.append([Ville.axe_u(a.x) + vo["decalage"], vo["ecart"] / 2.0 + 0.03])
	for tr in _ville.routes_rurales + [_ville.rail]:
		for k in range(1, tr.size()):
			for i in range(1, _pts.size()):
				var x = Geometry2D.segment_intersects_segment(tr[k - 1], tr[k], _pts[i - 1], _pts[i])
				if x != null and ponts.all(func(p): return absf(p[0] - x.x) > 0.1):
					var d: Vector2 = (tr[k] - tr[k - 1]).normalized()
					ponts.append([x.x, 0.10 / maxf(absf(d.y), 0.35)])


func _ajouter(nom: String, u: float, voie: float, sens: int, r: RandomNumberGenerator) -> void:
	var sp := Sprite2D.new()
	sp.texture = load("res://assets/riviere/peniche_%s.png" % nom)
	sp.hframes = 2
	sp.frame = 1 if sens > 0 else 0               # la marquise est à l'arrière
	sp.centered = false
	var c := sp.texture.get_height()
	sp.offset = -Vector2(c / 2.0, c / 2.0 + 60.0)
	sp.scale = Vector2.ONE * Ville.PX_M * TAILLE / PX
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	sp.material = _mat.duplicate()
	sp.material.set_shader_parameter("echelle", sp.scale.x)
	_ville.add_child(sp)
	_ville.move_child(sp, _ville.objets.get_index())               # sur l'eau, sous tout ce qui tient debout
	bateaux.append({"sp": sp, "u": u, "voie": voie, "sens": sens, "vitesse": 0.05, "phase": r.randf() * TAU})


func avancer(delta: float) -> void:
	if bateaux.is_empty():
		return
	_t += delta
	for b in bateaux:
		b["u"] += b["sens"] * b["vitesse"] * delta
		if b["u"] > _u1:                                             # au bout de la carte, une autre arrive par le même côté
			b["u"] = _u0
		elif b["u"] < _u0:
			b["u"] = _u1
		var sp: Sprite2D = b["sp"]
		sp.modulate.a = clampf(minf(b["u"] - _u0, _u1 - b["u"]) / 1.2, 0.0, 1.0)
		sp.position = Ville.ecran(b["u"], _ville.sol._v_riviere(_pts, b["u"]) + b["voie"]) + Vector2(0, sin(_t * 1.1 + b["phase"]) * 1.2)
		sp.material.set_shader_parameter("place", sp.position)
