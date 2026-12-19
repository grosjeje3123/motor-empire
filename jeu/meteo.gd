# Météo des saisons, par-dessus la ville : pluie d'automne, neige d'hiver. Dessinée à l'écran (elle ne dépend pas du
# zoom), sous les étiquettes de la carte. Quelques centaines de traits ou de flocons, déplacés à la main : pas de
# particules du moteur, pour rester sûr sur tablette.
extends Control

const PLUIE := 330
const NEIGE := 460

var genre := ""                  # "", "pluie" ou "neige"
var dense := false               # 0.9a6 : neige du grand froid
var _p: Array = []               # [position, vitesse, taille, phase]
var _t := 0.0
var _force := 0.0                # 0 à 1 : la météo arrive et s'en va en fondu


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## La surface à couvrir : celle de la carte (la nôtre peut rester nulle tant que la mise en page n'a pas tourné).
func _taille() -> Vector2:
	return size if size.x >= 1.0 and size.y >= 1.0 else get_parent_area_size()


func regler(g: String, forte := false) -> void:
	if g == genre and forte == dense:
		return
	genre = g
	dense = forte
	if g == "":
		return
	_p.clear()
	var r := RandomNumberGenerator.new()
	r.seed = 1950
	var n := PLUIE if g == "pluie" else (NEIGE * 2 if forte else NEIGE)        # hiver 1954 : il neige deux fois plus dru
	for i in n:
		var pos := Vector2(r.randf(), r.randf())
		if g == "pluie":
			_p.append([pos, r.randf_range(1100.0, 1500.0), r.randf_range(16.0, 28.0), 0.0])
		else:
			_p.append([pos, r.randf_range(55.0, 130.0), r.randf_range(1.6, 3.8), r.randf() * TAU])


func _process(delta: float) -> void:
	var cible := 1.0 if genre != "" else 0.0
	if _force != cible:
		_force = move_toward(_force, cible, delta / 5.0)
	if _force <= 0.0 or not is_visible_in_tree():
		if _force <= 0.0 and genre == "":
			_p.clear()
		return
	_t += delta
	var sz := _taille()
	if sz.x < 1.0 or sz.y < 1.0:
		return
	var pluie := not _p.is_empty() and float(_p[0][2]) > 8.0
	for q in _p:
		var pos: Vector2 = q[0]
		if pluie:
			pos += Vector2(-0.26, 1.0) * (float(q[1]) * delta) / sz
		else:
			pos += Vector2(sin(_t * 0.9 + float(q[3])) * 22.0, float(q[1])) * delta / sz
		if pos.y > 1.02:
			pos.y -= 1.04
		if pos.x < -0.02:
			pos.x += 1.04
		elif pos.x > 1.02:
			pos.x -= 1.04
		q[0] = pos
	queue_redraw()


func _draw() -> void:
	if _force <= 0.0 or _p.is_empty():
		return
	var sz := _taille()
	if float(_p[0][2]) > 8.0:
		draw_rect(Rect2(Vector2.ZERO, sz), Color(0.5, 0.56, 0.66, 0.09 * _force))      # un voile gris de pluie
		var col := Color(0.88, 0.92, 1.0, 0.42 * _force)
		for q in _p:
			var a: Vector2 = q[0] * sz
			draw_line(a, a + Vector2(-0.26, 1.0) * float(q[2]), col, 1.6)
	else:
		draw_rect(Rect2(Vector2.ZERO, sz), Color(0.92, 0.96, 1.0, 0.11 * _force))      # la pâleur d'un jour de neige
		var col := Color(1, 1, 1, 0.88 * _force)
		for q in _p:
			draw_circle(q[0] * sz, float(q[2]), col)
