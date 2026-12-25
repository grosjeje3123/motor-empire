# Courbes trimestrielles (valeur, chiffre d'affaires, résultat...), tracées à la main.
extends Control

const S = preload("res://jeu/style.gd")
const Fmt = preload("res://moteur/fmt.gd")

var series: Array = []      # [nom, [valeurs], couleur]
var aligner_fin := false    # 0.15a1 : une série plus courte finit avec les autres (un concurrent arrivé en cours de partie)
var titre := ""
var debut := 1950           # année du premier point
var barres := false         # histogramme (une seule série) plutôt que courbes


func _ready() -> void:
	resized.connect(queue_redraw)


func _draw() -> void:
	var f := S.police("SourceSans3", 500)
	var fb := S.police("SourceSans3", 700)
	draw_rect(Rect2(Vector2.ZERO, size), Color("fbf6ea"))
	draw_rect(Rect2(Vector2.ZERO, size), S.BORD, false, 1.0)
	if titre != "":
		draw_string(fb, Vector2(12, 22), titre, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, S.ENCRE)
	var n := 0
	var lo := 0.0
	var hi := 0.0
	for s in series:
		n = maxi(n, s[1].size())
		for v in s[1]:
			lo = minf(lo, v)
			hi = maxf(hi, v)
	var zone := Rect2(Vector2(70, 34), size - Vector2(84, 60))
	if n == 0:
		draw_string(f, zone.get_center() - Vector2(110, 0), "Les courbes apparaîtront au fil des trimestres.", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, S.ENCRE_DOUCE)
		return
	if hi - lo < 1:
		hi = lo + 1
	var marge := (hi - lo) * 0.08
	hi += marge
	if lo < 0:
		lo -= marge
	var y_de := func(v: float) -> float: return zone.end.y - (v - lo) / (hi - lo) * zone.size.y
	var x_de := func(i: int) -> float: return zone.position.x + (i + 0.5) / maxf(1, n) * zone.size.x
	# graduations
	for k in 5:
		var v := lo + (hi - lo) * k / 4.0
		var y: float = y_de.call(v)
		draw_line(Vector2(zone.position.x, y), Vector2(zone.end.x, y), Color("e4d8bf"), 1.0)
		draw_string(f, Vector2(4, y + 5), Fmt.money_short(v), HORIZONTAL_ALIGNMENT_LEFT, 62, 13, S.ENCRE_DOUCE)
	if lo < 0:
		draw_line(Vector2(zone.position.x, y_de.call(0.0)), Vector2(zone.end.x, y_de.call(0.0)), S.ENCRE_DOUCE, 1.0)
	for i in n:
		if i % 4 == 0:
			var x: float = x_de.call(i)
			draw_line(Vector2(x, zone.end.y), Vector2(x, zone.end.y + 4), S.ENCRE_DOUCE, 1.0)
			draw_string(f, Vector2(x - 14, zone.end.y + 18), str(debut + i / 4), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, S.ENCRE_DOUCE)
	# courbes
	var lx := size.x - 12.0
	for s in series:
		lx -= 30 + f.get_string_size(s[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
	for s in series:
		var pts := PackedVector2Array()
		var vals: Array = s[1]
		if barres:
			var w := zone.size.x / maxf(1, n) * 0.7
			for i in vals.size():
				var y0: float = y_de.call(0.0)
				var y1: float = y_de.call(vals[i])
				var col: Color = s[2] if vals[i] >= 0 else S.NEGATIF
				draw_rect(Rect2(x_de.call(i) - w / 2, minf(y0, y1), w, absf(y1 - y0)), col)
		else:
			for i in vals.size():
				pts.append(Vector2(x_de.call(i + (n - vals.size() if aligner_fin else 0)), y_de.call(vals[i])))
			if pts.size() >= 2:
				draw_polyline(pts, s[2], 2.5, true)
			elif pts.size() == 1:
				draw_circle(pts[0], 3, s[2])
		if series.size() > 1:
			draw_rect(Rect2(lx, 14, 14, 4), s[2])
			draw_string(f, Vector2(lx + 18, 21), s[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, S.ENCRE)
			lx += 30 + f.get_string_size(s[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
