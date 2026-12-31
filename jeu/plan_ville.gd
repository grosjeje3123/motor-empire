# Le plan d'une ville de la réserve (0.18a1), en petit : ses quartiers, les trois usines, les terrains de concession, la mer
# ou la rivière. Lu dans la carte elle-même (ville/cartes), sans bâtir la ville.
extends Control

const D = preload("res://moteur/D.gd")

const COULEURS := {"ouvrier": Color("b5654a"), "residentiel": Color("d9a65a"), "bourgeois": Color("7f9a5e"), "centre": Color("8a6d7c"),
		"industriel": Color("8b8f94"), "touristique": Color("6fa3b0")}
const NOMS := {"centre": "Centre", "ouvrier": "Ouvrier", "residentiel": "Pavillons", "bourgeois": "Bourgeois", "industriel": "Industriel", "touristique": "Touristique"}
const CHAMPS := Color("a9b886")
const EAU := Color("5f93a8")
const USINE := Color("3d3a36")

var ville := "":
	set(v):
		ville = v
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(D.fichier_ville(v)))
		_carte = d if d is Dictionary else {}
		queue_redraw()
var _carte := {}


## Le même angle que la ville : le nord-ouest en haut, la mer en bas à droite.
const K := 0.63
var _e := 1.0
var _o := Vector2.ZERO


func _p(x: float, y: float) -> Vector2:
	return _o + Vector2(x - y, (x + y) * K) * _e


func _losange(x: float, y: float, l: float, h: float, retrait: float, c: Color) -> void:
	draw_colored_polygon(PackedVector2Array([_p(x + retrait, y + retrait), _p(x + l - retrait, y + retrait), _p(x + l - retrait, y + h - retrait), _p(x + retrait, y + h - retrait)]), c)


func _draw() -> void:
	if _carte.is_empty():
		return
	# cadré sur la ville : la campagne lointaine déborde
	var boite := Rect2()
	var premiere := true
	for a in _carte["ilots"] + _carte["terrains"]:
		if a.get("famille", "") == "campagne":
			continue
		for q in [Vector2(a["i"], a["j"]), Vector2(a["i"] + a["l"], a["j"]), Vector2(a["i"] + a["l"], a["j"] + a["h"]), Vector2(a["i"], a["j"] + a["h"])]:
			var pt := Vector2(q.x - q.y, (q.x + q.y) * K)
			boite = Rect2(pt, Vector2.ZERO) if premiere else boite.expand(pt)
			premiere = false
	boite = boite.grow(1.2)
	_e = minf(size.x / boite.size.x, size.y / boite.size.y)
	_o = size / 2.0 - boite.get_center() * _e
	clip_contents = true
	draw_rect(Rect2(Vector2.ZERO, size), CHAMPS)
	var g := Vector2(float(_carte["grille"][0]), float(_carte["grille"][1]))
	for a in _carte["ilots"]:
		if a.get("sous_type", "") == "bois":
			_losange(a["i"], a["j"], a["l"], a["h"], 0.0, Color("7d9563"))
	for eau in _carte["eau"]:
		var pts := PackedVector2Array()
		for p in eau["trace"]:
			pts.append(_p(p[0], p[1]))
		if eau.get("type", "") == "mer":
			pts.append(_p(g.x + 12.0, float(eau["trace"][-1][1])))
			pts.append(_p(g.x + 12.0, float(eau["trace"][0][1])))
			draw_colored_polygon(pts, EAU)
		else:
			draw_polyline(pts, EAU, 1.0 * _e, true)
	for v in _carte["voies"]:
		if v["classe"] == "route":
			draw_line(_p(v["de"][0], v["de"][1]), _p(v["a"][0], v["a"][1]), Color("f3ead6"), maxf(1.0, 0.25 * _e), true)
	for a in _carte["ilots"] + _carte["terrains"]:
		if a.get("famille", "") == "campagne":
			continue
		_losange(a["i"], a["j"], a["l"], a["h"], 0.08, COULEURS.get(a.get("quartier", ""), Color("b0a898")))
		var u: String = a.get("usage", "")
		if u == "concession":
			_losange(a["i"], a["j"], a["l"], a["h"], 0.2, Color("fbf6ea"))
		elif u != "":
			_losange(a["i"], a["j"], a["l"], a["h"], 0.25, USINE)
		elif a.get("lieu", "") == "mairie_place":
			draw_circle(_p(a["i"] + a["l"] / 2.0, a["j"] + a["h"] / 2.0), 0.4 * _e, Color("fbf6ea"))
	draw_rect(Rect2(Vector2.ZERO, size), Color("6e5236"), false, 2.0)
