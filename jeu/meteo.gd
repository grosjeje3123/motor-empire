# Météo des saisons, par-dessus la ville : pluie d'automne, neige d'hiver. Dessinée à l'écran (elle ne dépend pas du
# zoom), sous les étiquettes de la carte.
# 0.10a18 : les flocons et les gouttes ne sont plus redessinés un par un à chaque image (460 à 920 cercles, autant
# d'appels de dessin : la neige faisait tomber les tablettes à quelques images par seconde). Ils forment un seul
# MultiMesh : chaque flocon garde son point de départ, sa vitesse et sa taille, et c'est la carte graphique qui le fait
# tomber, osciller et reboucler en haut de l'écran. Un appel de dessin, aucun calcul par image côté script.
extends Control

const PLUIE := 330
const NEIGE := 460

const SHADER := """
shader_type canvas_item;
uniform vec2 taille = vec2(1920.0, 1080.0);
uniform float force = 0.0;
uniform bool pluie = false;
uniform float temps = 0.0;            // 0.11a6 : le temps de la ville, arrêté en pause (TIME ne s'arrêtait pas)
uniform vec4 couleur : source_color = vec4(1.0);
varying vec2 local;
void vertex() {
	vec4 d = INSTANCE_CUSTOM;                 // départ x, départ y (0 à 1), vitesse / 2000, taille / 40
	float vitesse = d.z * 2000.0;
	float t = temps;
	vec2 p;
	local = VERTEX;
	if (pluie) {
		float l = d.w * 40.0;
		vec2 dir = normalize(vec2(-0.26, 1.0));
		p = vec2(d.x * taille.x - 0.26 * vitesse * t, d.y * taille.y + vitesse * t);
		p = (mod(p / taille + 0.02, 1.04) - 0.02) * taille;
		VERTEX = p + dir * (VERTEX.y + 0.5) * l * 1.03 + vec2(dir.y, -dir.x) * VERTEX.x * 1.6;
	} else {
		float phase = fract(d.x * 7.31 + d.y * 3.17) * 6.2832;
		p = vec2(d.x * taille.x - 22.0 / 0.9 * cos(0.9 * t + phase), d.y * taille.y + vitesse * t);
		p = (mod(p / taille + 0.02, 1.04) - 0.02) * taille;
		VERTEX = p + VERTEX * (d.w * 40.0) * 2.3;
	}
}
void fragment() {
	float a = force * couleur.a;
	if (!pluie) {
		a *= 1.0 - smoothstep(0.38, 0.47, length(local));    // flocon rond, au bord adouci
	}
	COLOR = vec4(couleur.rgb, a);
}
"""

var genre := ""                  # "", "pluie" ou "neige"
var dense := false               # 0.9a6 : neige du grand froid
var _force := 0.0                # 0 à 1 : la météo arrive et s'en va en fondu
var _mm: MultiMesh
var _mmi: MultiMeshInstance2D
var _mat: ShaderMaterial
var _taille := Vector2.ZERO


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mat = ShaderMaterial.new()
	_mat.shader = Shader.new()
	_mat.shader.code = SHADER
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_2D
	_mm.use_custom_data = true
	var quad := ArrayMesh.new()
	var tableaux := []
	tableaux.resize(Mesh.ARRAY_MAX)
	tableaux[Mesh.ARRAY_VERTEX] = PackedVector2Array([Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(0.5, 0.5), Vector2(-0.5, 0.5)])
	tableaux[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])
	tableaux[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	quad.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, tableaux)
	_mm.mesh = quad
	_mm.custom_aabb = AABB(Vector3(-200, -200, -1), Vector3(8000, 8000, 2))     # tout l'écran : jamais écarté
	_mmi = MultiMeshInstance2D.new()
	_mmi.multimesh = _mm
	_mmi.material = _mat
	_mmi.visible = false
	add_child(_mmi)


## La surface à couvrir : celle de la carte (la nôtre peut rester nulle tant que la mise en page n'a pas tourné).
func _taille_ecran() -> Vector2:
	return size if size.x >= 1.0 and size.y >= 1.0 else get_parent_area_size()


func regler(g: String, forte := false) -> void:
	if g == genre and forte == dense:
		return
	genre = g
	dense = forte
	if g == "":
		return
	var r := RandomNumberGenerator.new()
	r.seed = 1950
	var n := PLUIE if g == "pluie" else (NEIGE * 2 if forte else NEIGE)        # hiver 1954 : il neige deux fois plus dru
	_mm.instance_count = n
	for i in n:
		var pos := Vector2(r.randf(), r.randf())
		var vitesse: float
		var t: float
		if g == "pluie":
			vitesse = r.randf_range(1100.0, 1500.0)
			t = r.randf_range(16.0, 28.0)
		else:
			vitesse = r.randf_range(55.0, 130.0)
			t = r.randf_range(1.6, 3.8)
		_mm.set_instance_transform_2d(i, Transform2D.IDENTITY)
		_mm.set_instance_custom_data(i, Color(pos.x, pos.y, vitesse / 2000.0, t / 40.0))
	var pluie := g == "pluie"
	_mat.set_shader_parameter("pluie", pluie)
	_mat.set_shader_parameter("couleur", Color(0.88, 0.92, 1.0, 0.42) if pluie else Color(1, 1, 1, 0.88))


var allure := 1.0                    # réglée par la carte : 0 en pause
var _temps := 0.0


func _process(delta: float) -> void:
	if allure > 0.0 and _mmi.visible:
		_temps = fmod(_temps + delta, 3600.0)
		_mat.set_shader_parameter("temps", _temps)
	var cible := 1.0 if genre != "" else 0.0
	if _force == cible:
		if _force <= 0.0 and _mmi.visible:
			_mmi.visible = false
			queue_redraw()
		return
	_force = move_toward(_force, cible, delta / 5.0)
	_mat.set_shader_parameter("force", _force)
	_mmi.visible = _force > 0.0
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and _mat != null:
		_taille = _taille_ecran()
		_mat.set_shader_parameter("taille", _taille)
		queue_redraw()


func _draw() -> void:
	if _force <= 0.0:
		return
	var sz := _taille_ecran()
	if sz != _taille:
		_taille = sz
		_mat.set_shader_parameter("taille", sz)
	if _mat.get_shader_parameter("pluie"):
		draw_rect(Rect2(Vector2.ZERO, sz), Color(0.5, 0.56, 0.66, 0.09 * _force))      # un voile gris de pluie
	else:
		draw_rect(Rect2(Vector2.ZERO, sz), Color(0.92, 0.96, 1.0, 0.11 * _force))      # la pâleur d'un jour de neige
