# La réclame à la télévision (0.17a1) : un poste de 1968 et trente secondes de noir et blanc où passe la voiture du joueur.
# Trois plans qui tournent en boucle : la route, la voiture en grand, la marque et son slogan. Rien ici ne compte dans la
# partie. Le poste est dessiné ; l'image est rendue à part, puis passe dans un tube (gris, lignes, bords ronds).
extends Control

const S = preload("res://jeu/style.gd")
const U = preload("res://jeu/ui.gd")
const T = preload("res://moteur/types.gd")
const Journal = preload("res://jeu/journal.gd")

const PLANS := [4.6, 4.6, 4.2]        # durée de chaque plan, en secondes
const TAILLE := Vector2(760, 560)
const VITRE := Rect2(54, 46, 500, 400)
const TUBE := """shader_type canvas_item;
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	vec2 q = p * (1.0 + 0.035 * dot(p.yx, p.yx));
	vec2 uv = q * 0.5 + 0.5;
	vec3 c = texture(TEXTURE, clamp(uv, 0.0, 1.0)).rgb;
	float g = dot(c, vec3(0.32, 0.56, 0.12));
	g = clamp((g - 0.5) * 1.18 + 0.52, 0.0, 1.0);
	g *= 0.90 + 0.10 * sin(uv.y * 400.0 * 3.14159);
	g += 0.05 * smoothstep(0.03, 0.0, abs(fract(uv.y - TIME * 0.12) - 0.5)) ;
	g += (fract(sin(dot(uv * 311.0 + TIME, vec2(12.9898, 78.233))) * 43758.5453) - 0.5) * 0.06;
	float bord = length(max(abs(p) - vec2(0.80), 0.0)) / 0.20;
	g *= 1.0 - 0.35 * dot(p, p) * 0.5;
	COLOR = vec4(vec3(0.93, 0.99, 1.06) * g, 1.0 - smoothstep(0.94, 1.0, bord));
}"""

var modele: T.Model
var temps := 0.0
var _vue: SubViewport
var _scene: Node2D
var _titre: Label
var _sous: Label
var _voiture: TextureRect
var _marque: Control


func _init(m: T.Model = null) -> void:
	modele = m
	custom_minimum_size = TAILLE
	size = TAILLE
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	var cadre := SubViewportContainer.new()
	cadre.position = VITRE.position
	cadre.size = VITRE.size
	cadre.stretch = true
	cadre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = TUBE
	cadre.material = mat
	add_child(cadre)
	_vue = SubViewport.new()
	_vue.size = Vector2i(VITRE.size)
	_vue.disable_3d = true
	cadre.add_child(_vue)
	_scene = _Route.new()
	_vue.add_child(_scene)
	var body := modele.spec.body if modele != null else "berline"
	_voiture = Jeu.image_voiture(Jeu.joueur, body, Vector2(320, 288), modele)
	_voiture.size = Vector2(320, 288)
	_voiture.pivot_offset = Vector2(160, 144)
	_voiture.modulate = Color(1.9, 1.9, 1.9)          # une peinture sombre ferait une tache noire dans le poste
	_vue.add_child(_voiture)
	_marque = Jeu.pastille(Jeu.joueur, 150)
	_marque.position = Vector2(175, 66)
	_vue.add_child(_marque)
	_titre = _ligne(46, 700)
	_sous = _ligne(24, 500)
	_montrer()


func _ligne(taille: int, graisse: int) -> Label:
	var l := U.label("", taille, Color("f7f4ea"), graisse)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = VITRE.size.x - 50
	l.size.x = VITRE.size.x - 50
	l.position.x = 25
	l.add_theme_color_override("font_outline_color", Color(0.05, 0.05, 0.05))
	l.add_theme_constant_override("outline_size", 8)
	_vue.add_child(l)
	return l


func _process(delta: float) -> void:
	temps = fmod(temps + delta, PLANS[0] + PLANS[1] + PLANS[2])
	_scene.t += delta
	_montrer()


func plan() -> int:
	return 0 if temps < PLANS[0] else (1 if temps < PLANS[0] + PLANS[1] else 2)


func _montrer() -> void:
	var k := plan()
	var u: float = (temps - [0.0, PLANS[0], PLANS[0] + PLANS[1]][k]) / PLANS[k]
	var body := modele.spec.body if modele != null else "berline"
	_scene.nu = k != 0
	_scene.queue_redraw()
	_voiture.visible = k < 2
	_marque.visible = k == 2
	match k:
		0:                                        # la route : la voiture tient sa place, le paysage défile
			_voiture.scale = Vector2.ONE * 0.92
			_voiture.position = Vector2(lerpf(150, 60, u), lerpf(20, 82, u)) + Vector2(0, sin(_scene.t * 13.0) * 1.1)
			_titre.text = ""
			_sous.text = "Elle est faite pour la route." if u > 0.45 else ""
			_sous.position.y = 338
		1:
			_voiture.scale = Vector2.ONE * lerpf(1.25, 1.42, u)
			_voiture.position = Vector2(92, 60)
			_titre.text = modele.name if modele != null else ""
			_titre.position.y = 18
			_sous.text = String(Journal.SLOGANS.get(body, "")) if u > 0.35 else ""
			_sous.position.y = 344
		2:
			_titre.text = Jeu.joueur.name
			_titre.position.y = 226
			_sous.text = "Chez votre concessionnaire." if u > 0.3 else ""
			_sous.position.y = 300


## Le poste : un coffre de bois verni, le masque clair du tube, le haut-parleur et ses boutons.
func _draw() -> void:
	var bois := Color("6d4527")
	draw_rect(Rect2(26, 22, 708, 460), Color(0, 0, 0, 0.18))
	draw_style_box(_boite(bois, 18), Rect2(20, 14, 708, 460))
	draw_style_box(_boite(bois.lightened(0.12), 14), Rect2(28, 22, 692, 444))
	for k in 9:                                       # le veinage
		var y := 40.0 + k * 48.0
		draw_line(Vector2(34, y), Vector2(714, y + sin(k * 2.3) * 9.0), Color(0.25, 0.14, 0.06, 0.22), 2.0)
	draw_style_box(_boite(Color("e6dcc4"), 34), Rect2(38, 30, 532, 432))
	draw_style_box(_boite(Color("1b1a18"), 30), Rect2(46, 38, 516, 416))
	draw_style_box(_boite(Color("d9c9a3"), 10), Rect2(586, 40, 122, 414))
	for k in 17:                                      # la toile du haut-parleur
		draw_line(Vector2(598, 212 + k * 13), Vector2(696, 212 + k * 13), Color("8d7850"), 3.0)
	for k in 2:
		var c := Vector2(647, 88 + 70 * k)
		draw_circle(c, 25, Color("5a3a20"))
		draw_circle(c, 21, Color("c9ab6a"))
		draw_circle(c, 15, Color("e9d6a4"))
		draw_line(c, c + Vector2(0, -18).rotated(0.7 + 1.4 * k), Color("5a3a20"), 4.0)
	for x in [120.0, 628.0]:                          # les pieds en compas
		draw_line(Vector2(x, 472), Vector2(x + (-26.0 if x < 300.0 else 26.0), 546), Color("3c2614"), 11.0)


func _boite(c: Color, r: int) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = c
	b.set_corner_radius_all(r)
	b.anti_aliasing = true
	return b


## Le décor des plans : la route en biais et ses arbres, ou un fond de studio.
class _Route extends Node2D:
	const E := Vector2(-0.846, 0.533)              # le sens de la marche à l'écran
	var t := 0.0
	var nu := false

	func _draw() -> void:
		if nu:
			for k in 20:
				draw_rect(Rect2(0, k * 20, 500, 21), Color(0.30, 0.30, 0.30).lerp(Color(0.66, 0.66, 0.66), 1.0 - absf(k - 9.0) / 11.0))
			return
		draw_rect(Rect2(0, 0, 500, 400), Color(0.47, 0.52, 0.42))
		var r := RandomNumberGenerator.new()
		r.seed = 5
		for k in 8:                                    # des champs
			var p := Vector2(r.randf_range(-80, 520), r.randf_range(-40, 420)) - E * fmod(t * 210.0 + k * 90.0, 700.0)
			var f := Vector2(fposmod(p.x + 200.0, 900.0) - 200.0, fposmod(p.y + 200.0, 800.0) - 200.0)
			draw_colored_polygon(PackedVector2Array([f, f + Vector2(150, -94), f + Vector2(250, -30), f + Vector2(100, 64)]), Color(0.55, 0.58, 0.45) if k % 2 == 0 else Color(0.40, 0.46, 0.36))
		var c := Vector2(246, 212)
		var n := Vector2(0.846, 0.533)
		for b in [[92.0, Color(0.62, 0.60, 0.54)], [80.0, Color(0.30, 0.30, 0.31)]]:
			draw_colored_polygon(PackedVector2Array([c - E * 520 - n * b[0], c + E * 520 - n * b[0], c + E * 520 + n * b[0], c - E * 520 + n * b[0]]), b[1])
		for k in 12:                                   # la bande jaune défile
			var s := fposmod(k * 92.0 - t * 330.0, 1104.0) - 552.0
			var p := c + E * s - n * 4.0
			draw_line(p, p + E * 44.0, Color(0.93, 0.91, 0.82), 6.0)
		for k in 14:                                   # les platanes
			var cote := -1.0 if k % 2 == 0 else 1.0
			var s := fposmod(k * 88.0 - t * 330.0, 1232.0) - 616.0
			var p := c + E * s + n * cote * 122.0
			draw_circle(p + Vector2(16, 6), 24.0, Color(0, 0, 0, 0.20))
			draw_line(p, p + Vector2(0, -44), Color(0.36, 0.33, 0.28), 7.0)
			for g in [[0, -66, 30], [-17, -52, 21], [18, -54, 22]]:
				draw_circle(p + Vector2(g[0], g[1]), g[2], Color(0.27, 0.33, 0.24))
			draw_circle(p + Vector2(-8, -76), 15.0, Color(0.38, 0.45, 0.33))
