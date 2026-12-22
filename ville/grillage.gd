extends "res://ville/dessin_fige.gd"
## Un tronçon du grillage du circuit d'essai (0.10a12) : poteaux vert sombre, lisse haute, grillage léger. Dessiné à
## l'écran, posé au point le plus en avant du tronçon pour se ranger à sa profondeur parmi les dessins de la ville.

const HAUT := 17.0                 # ≈ 1,25 m (13,6 pixels par mètre de hauteur)
const POTEAU := Color("3e4f3e")
const LISSE := Color("4c5f4a")
const MAILLE := Color(0.36, 0.44, 0.36, 0.22)

var _a := Vector2.ZERO
var _b := Vector2.ZERO


func poser(a: Vector2, b: Vector2) -> void:
	var avant := a if a.y >= b.y else b
	position = avant
	_a = a - avant
	_b = b - avant
	redessiner()


func _formes() -> void:          # 0.11a4 : rangé une fois dans un maillage (un seul appel de dessin)
	var h := Vector2(0, -HAUT)
	_d_poly(PackedVector2Array([_a, _b, _b + h, _a + h]), MAILLE)
	var n := maxi(1, int(round(_a.distance_to(_b) / 34.0)))
	for k in n + 1:
		var p := _a.lerp(_b, float(k) / n)
		_d_line(p, p + h * 1.06, POTEAU, 1.6, true)
	_d_line(_a + h, _b + h, LISSE, 1.2, true)
	_d_line(_a + h * 0.08, _b + h * 0.08, Color(LISSE, 0.7), 0.8, true)
