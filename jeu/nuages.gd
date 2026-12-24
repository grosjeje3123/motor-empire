# Les ombres des nuages (0.14a2) : par beau temps (printemps, été), de grandes ombres douces glissent sur la ville,
# toits et rues compris, poussées par le vent vers la droite comme les fumées. Un seul dessin, par-dessus la ville :
# un grand rectangle et un bruit qui défile. Rien en automne ni en hiver (le ciel est couvert), ni en mode économie.
extends Node2D

const SHADER := """
shader_type canvas_item;
uniform sampler2D bruit : repeat_enable, filter_linear;
uniform float force = 0.0;
uniform vec2 derive = vec2(0.0);
uniform vec3 teinte = vec3(0.05, 0.07, 0.14);
varying vec2 monde;
void vertex() {
	monde = VERTEX;
}
void fragment() {
	// au sol, donc écrasé comme le plan : les nuages sont des ovales couchés
	vec2 p = vec2(monde.x, monde.y / 0.63) / 5600.0 + derive;
	float n = texture(bruit, p).r * 0.68 + texture(bruit, p * 2.3 + vec2(0.37, 0.11) - derive * 0.5).r * 0.32;
	COLOR = vec4(teinte, smoothstep(0.54, 0.72, n) * force);
}
"""
const VENT := Vector2(-0.011, 0.0035)       # en tuiles de bruit par seconde : les ombres vont vers la droite

var force := 0.0                  # opacité montrée (0 : rien n'est dessiné)
var cible := 0.0
var allure := 1.0                 # 0 en pause
var _derive := Vector2.ZERO
var _rect := Rect2()
var _mat: ShaderMaterial


func _init() -> void:
	_mat = ShaderMaterial.new()
	_mat.shader = Shader.new()
	_mat.shader.code = SHADER
	_mat.set_shader_parameter("bruit", _bruit())
	material = _mat
	visible = false


## Un bruit de valeurs qui se raccorde bord à bord : deux grilles (6 et 13 cases), lissées.
static func _bruit() -> ImageTexture:
	var n := 128
	var r := RandomNumberGenerator.new()
	r.seed = 1955
	var grilles := []
	for cases in [6, 13]:
		var g := PackedFloat32Array()
		for k in cases * cases:
			g.append(r.randf())
		grilles.append([cases, g])
	var img := Image.create(n, n, false, Image.FORMAT_R8)
	for y in n:
		for x in n:
			var v := 0.0
			var poids := [0.7, 0.3]
			for i in 2:
				var cases: int = grilles[i][0]
				var g: PackedFloat32Array = grilles[i][1]
				var fx := float(x) / n * cases
				var fy := float(y) / n * cases
				var x0 := int(fx)
				var y0 := int(fy)
				var tx := smoothstep(0.0, 1.0, fx - x0)
				var ty := smoothstep(0.0, 1.0, fy - y0)
				var x1 := (x0 + 1) % cases
				var y1 := (y0 + 1) % cases
				v += poids[i] * lerpf(lerpf(g[y0 * cases + x0], g[y0 * cases + x1], tx), lerpf(g[y1 * cases + x0], g[y1 * cases + x1], tx), ty)
			img.set_pixel(x, y, Color(v, v, v))
	return ImageTexture.create_from_image(img)


## Le rectangle à couvrir (l'emprise de la carte, en pixels du monde).
func couvrir(r: Rect2) -> void:
	_rect = r
	queue_redraw()


## L'opacité à atteindre : elle vient et s'en va en fondu.
func regler(f: float) -> void:
	cible = f


func avancer(delta: float) -> void:
	if force != cible:
		force = move_toward(force, cible, delta * 0.04)
		_mat.set_shader_parameter("force", force)
		visible = force > 0.001
	if visible and allure > 0.0:
		_derive += VENT * delta * allure
		_derive = Vector2(fposmod(_derive.x, 1.0), fposmod(_derive.y, 1.0))
		_mat.set_shader_parameter("derive", _derive)


func _draw() -> void:
	if _rect.size != Vector2.ZERO:
		draw_rect(_rect, Color.WHITE)
