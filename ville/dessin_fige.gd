extends Node2D
## Dessin vectoriel figé (0.10a18). Les décors dessinés en vecteurs (guirlandes, étals, parasols, champs moissonnés…)
## faisaient un appel de dessin par forme, à chaque image : des milliers en été, qui faisaient ramer les tablettes.
## Une classe qui hérite de celle-ci écrit ses formes dans _formes() avec _d_poly, _d_line, _d_polyline, _d_rect,
## _d_circle, _d_arc (mêmes arguments que draw_colored_polygon, draw_line… : il suffit de renommer) ; elles sont rangées
## une fois dans un maillage que la carte graphique trace d'un coup. Ce qui bouge se dessine dans _dessus(), à chaque
## dessin, par-dessus. _cle() distingue des variantes gardées chacune en mémoire (les ampoules qui clignotent) ;
## redessiner() oublie les maillages quand les formes ont changé.

var cotes_cercle := 32               # côtés d'un cercle (moins pour les petits ronds nombreux)

var uv_courant := Vector2.ZERO       # rangé avec chaque sommet : un shader peut s'en servir (les nageurs qui flottent)
var _caches := {}                    # clé -> ArrayMesh
var _sv := PackedVector2Array()
var _sc := PackedColorArray()
var _su := PackedVector2Array()
var _si := PackedInt32Array()


## Les formes ont changé : on refera le maillage au prochain dessin.
func redessiner() -> void:
	_caches.clear()
	queue_redraw()


func _cle() -> Variant:
	return 0


func _formes() -> void:
	pass


func _dessus() -> void:
	pass


func _draw() -> void:
	var k = _cle()
	if not _caches.has(k):
		_caches[k] = _enregistrer()
	var m: ArrayMesh = _caches[k]
	if m.get_surface_count() > 0:
		draw_mesh(m, null)
	_dessus()


func _enregistrer() -> ArrayMesh:
	_sv = PackedVector2Array()
	_sc = PackedColorArray()
	_su = PackedVector2Array()
	_si = PackedInt32Array()
	_formes()
	var m := ArrayMesh.new()
	if not _si.is_empty():
		var tableaux := []
		tableaux.resize(Mesh.ARRAY_MAX)
		tableaux[Mesh.ARRAY_VERTEX] = _sv
		tableaux[Mesh.ARRAY_COLOR] = _sc
		tableaux[Mesh.ARRAY_TEX_UV] = _su
		tableaux[Mesh.ARRAY_INDEX] = _si
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, tableaux)
	_sv = PackedVector2Array()
	_sc = PackedColorArray()
	_su = PackedVector2Array()
	_si = PackedInt32Array()
	return m


func _sommets(points: PackedVector2Array, couleur: Color) -> int:
	var base := _sv.size()
	_sv.append_array(points)
	var n := points.size()
	var cols := PackedColorArray()
	cols.resize(n)
	cols.fill(couleur)
	_sc.append_array(cols)
	var u := PackedVector2Array()
	u.resize(n)
	u.fill(uv_courant)
	_su.append_array(u)
	return base


func _d_poly(points: PackedVector2Array, couleur: Color, _uv = null, _tex = null) -> void:
	if points.size() < 3:
		return
	var idx := Geometry2D.triangulate_polygon(points)
	if idx.is_empty():
		return
	var base := _sommets(points, couleur)
	for k in idx:
		_si.append(base + k)


func _quad(a: Vector2, b: Vector2, c: Vector2, d: Vector2, couleur: Color) -> void:
	var base := _sommets(PackedVector2Array([a, b, c, d]), couleur)
	_si.append_array(PackedInt32Array([base, base + 1, base + 2, base, base + 2, base + 3]))


func _d_line(a: Vector2, b: Vector2, couleur: Color, w := 1.0, _aa := false) -> void:
	var t := (b - a).orthogonal().normalized() * (w if w > 0.0 else 1.0) * 0.5
	_quad(a + t, b + t, b - t, a - t, couleur)


func _d_polyline(points: PackedVector2Array, couleur: Color, w := 1.0, _aa := false) -> void:
	var n := points.size()
	if n < 2:
		return
	w = w if w > 0.0 else 1.0
	var bords := PackedVector2Array()
	bords.resize(n * 2)
	var prec := Vector2.ZERO
	for i in n:
		var t: Vector2
		if i == n - 1:
			t = prec
		else:
			t = (points[i + 1] - points[i]).normalized().orthogonal()
			if i == 0:
				prec = t
		var tg := (t + prec).normalized() * w * 0.5
		bords[i * 2] = points[i] + tg
		bords[i * 2 + 1] = points[i] - tg
		prec = t
	var base := _sommets(bords, couleur)
	for i in n - 1:
		var k := base + i * 2
		_si.append_array(PackedInt32Array([k, k + 2, k + 3, k, k + 3, k + 1]))


func _d_rect(r: Rect2, couleur: Color, plein := true, w := -1.0, _aa := false) -> void:
	if not plein:
		w = w if w > 0.0 else 1.0
		if w >= r.size.x or w >= r.size.y:
			r = r.grow(0.5 * w)
			plein = true
	if plein:
		_quad(r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y), couleur)
		return
	var o := 0.5 * w
	for b in [Rect2(r.position + Vector2(-o, -o), Vector2(r.size.x + w, w)), Rect2(r.position + Vector2(r.size.x - o, o), Vector2(w, r.size.y - w)),
			Rect2(r.position + Vector2(-o, r.size.y - o), Vector2(r.size.x + w, w)), Rect2(r.position + Vector2(-o, o), Vector2(w, r.size.y - w))]:
		_quad(b.position, Vector2(b.end.x, b.position.y), b.end, Vector2(b.position.x, b.end.y), couleur)


func _d_circle(c: Vector2, rayon: float, couleur: Color, plein := true, w := -1.0, _aa := false) -> void:
	if not plein:
		_d_arc(c, rayon, 0.0, TAU, cotes_cercle, couleur, w)
		return
	var pts := PackedVector2Array()
	pts.resize(cotes_cercle)
	for k in cotes_cercle:
		var a := TAU * k / cotes_cercle
		pts[k] = c + Vector2(cos(a), sin(a)) * rayon
	var base := _sommets(pts, couleur)
	for k in range(1, cotes_cercle - 1):
		_si.append_array(PackedInt32Array([base, base + k, base + k + 1]))


func _d_arc(c: Vector2, rayon: float, debut: float, fin: float, cotes: int, couleur: Color, w := -1.0, _aa := false) -> void:
	var pts := PackedVector2Array()
	for k in cotes + 1:
		var a := debut + (fin - debut) * k / cotes
		pts.append(c + Vector2(cos(a), sin(a)) * rayon)
	_d_polyline(pts, couleur, w if w > 0.0 else 1.0)
