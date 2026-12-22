extends "res://ville/dessin_fige.gd"
## Bâtiment provisoire : un volume, avec toit plat ou à deux pentes, et un rez-de-chaussée de couleur
## (commerces). L'origine est le coin sud (le plus bas à l'écran).

var nord := Vector2.ZERO
var est := Vector2.ZERO
var ouest := Vector2.ZERO
var hauteur := 100.0
var couleur := Color.WHITE
var toit := "plat"                 # "plat", "u" (faîtage parallèle à u) ou "v"
var hauteur_toit := 0.0
var couleur_toit := Color("5d6066")
var rdc := Color.TRANSPARENT       # bandeau du rez-de-chaussée (vitrines, stores)
var toit_colore := false           # toit plat de la couleur du toit (zinc, terrasse) plutôt que du mur


func _cle() -> Variant:
	return hash([nord, est, ouest, hauteur, couleur, toit, hauteur_toit, couleur_toit, rdc, toit_colore])


func _formes() -> void:          # 0.11a4 : rangé une fois dans un maillage (un seul appel de dessin)
	var h := Vector2(0, -hauteur)
	var bord := couleur.darkened(0.45)
	var gauche := PackedVector2Array([ouest, Vector2.ZERO, h, ouest + h])
	var droite := PackedVector2Array([Vector2.ZERO, est, est + h, h])
	_d_poly(gauche, couleur.darkened(0.12))
	_d_poly(droite, couleur.darkened(0.30))
	if rdc.a > 0:
		var b := Vector2(0, -minf(hauteur * 0.3, 34.0))
		_d_poly(PackedVector2Array([ouest, Vector2.ZERO, b, ouest + b]), rdc.darkened(0.05))
		_d_poly(PackedVector2Array([Vector2.ZERO, est, est + b, b]), rdc.darkened(0.25))
	_contour(gauche, bord)
	_contour(droite, bord)
	var t := Vector2(0, -hauteur_toit)
	var nh := nord + h
	var eh := est + h
	var oh := ouest + h
	if toit == "u" and hauteur_toit > 0:
		# faîtage du milieu du côté ouest-sud... au milieu du côté nord-est : deux pans, pignon côté est
		var f1 := (nh + oh) / 2 + t
		var f2 := (eh + h) / 2 + t
		var arriere := PackedVector2Array([nh, eh, f2, f1])
		var avant := PackedVector2Array([f1, f2, h, oh])
		var pignon := PackedVector2Array([h, eh, f2])
		_d_poly(arriere, couleur_toit.lightened(0.10))
		_d_poly(pignon, couleur.darkened(0.30))
		_d_poly(avant, couleur_toit.darkened(0.05))
		_contour(pignon, bord)
		_contour(avant, couleur_toit.darkened(0.45))
	elif toit == "v" and hauteur_toit > 0:
		var f1 := (nh + eh) / 2 + t
		var f2 := (oh + h) / 2 + t
		var arriere := PackedVector2Array([nh, f1, f2, oh])
		var avant := PackedVector2Array([f1, eh, h, f2])
		var pignon := PackedVector2Array([oh, h, f2])
		_d_poly(arriere, couleur_toit.lightened(0.12))
		_d_poly(pignon, couleur.darkened(0.12))
		_d_poly(avant, couleur_toit.darkened(0.12))
		_contour(pignon, bord)
		_contour(avant, couleur_toit.darkened(0.45))
	else:
		var dessus := PackedVector2Array([nh, eh, h, oh])
		_d_poly(dessus, couleur_toit if toit_colore else couleur.lightened(0.05))
		_contour(dessus, bord)


func _contour(poly: PackedVector2Array, c: Color) -> void:
	var ferme: PackedVector2Array = poly.duplicate()
	ferme.append(poly[0])
	_d_polyline(ferme, c, 1.6, true)
