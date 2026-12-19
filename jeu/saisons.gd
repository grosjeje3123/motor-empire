# Ce que la saison laisse sur la ville (0.9a5) : en hiver la neige tient au sol et sur le haut des toits, des arbres
# et du mobilier ; en automne des flaques restent le long des caniveaux. Le sol est blanchi par un shader (moins sur
# la chaussée sombre, où les voitures la chassent) ; le haut de chaque dessin fixe aussi, sur une bande qui suit sa
# silhouette. Les flaques sont dessinées une fois, dans le plan de la ville.
extends RefCounted

const Ville = preload("res://ville/ville.gd")

const SHADER_SOL := """
shader_type canvas_item;
uniform float neige = 0.0;
void fragment() {
	vec4 c = COLOR;
	float lum = dot(c.rgb, vec3(0.3, 0.59, 0.11));
	float k = neige * (0.42 + 0.5 * smoothstep(0.3, 0.6, lum));
	k *= 1.0 - smoothstep(0.03, 0.12, c.b - max(c.r, c.g));      // pas sur l'eau : la mer ne gèle pas
	COLOR.rgb = mix(c.rgb, vec3(0.93, 0.95, 0.99), k);
}
"""

const SHADER_DECOR := """
shader_type canvas_item;
uniform float neige = 0.0;
uniform float epaisseur = 42.0;
void fragment() {
	vec4 c = COLOR;
	if (c.a > 0.05 && neige > 0.0) {
		float d = 1.0;
		for (int i = 1; i <= 5; i++) {
			float y = UV.y - epaisseur * float(i) / 5.0 * TEXTURE_PIXEL_SIZE.y;
			float a = y < 0.0 ? 0.0 : texture(TEXTURE, vec2(UV.x, y)).a;
			if (a < 0.5) {
				d = float(i - 1) / 5.0;
				break;
			}
		}
		// une couche franche, au bord adouci : d = 0 tout en haut, 0,8 au bas de la bande
		float k = d < 0.5 ? 0.93 : (d < 0.7 ? 0.72 : (d < 0.9 ? 0.34 : 0.0));
		COLOR.rgb = mix(c.rgb, vec3(0.95, 0.97, 1.0), k * neige);
	}
}
"""

var _ville: Ville
var _mat_sol: ShaderMaterial
var _mat_decor: ShaderMaterial
var _flaques: Node2D
var _fondu: Tween
var neige := 0.0                     # 0 : rien ; 1 : la neige tient
var enneige := false
var mouille := false


func _init(ville: Ville) -> void:
	_ville = ville
	var s1 := Shader.new()
	s1.code = SHADER_SOL
	_mat_sol = ShaderMaterial.new()
	_mat_sol.shader = s1
	var s2 := Shader.new()
	s2.code = SHADER_DECOR
	_mat_decor = ShaderMaterial.new()
	_mat_decor.shader = s2
	_flaques = _Flaques.new()
	_flaques.ville = ville
	_flaques.transform = ville.sol.transform
	_flaques.visible = false
	_flaques.modulate = Color(1, 1, 1, 0)
	ville.add_child(_flaques)
	ville.move_child(_flaques, ville.objets.get_index())


## Met la ville à la saison : "hiver" pose la neige, "automne" les flaques, le reste les retire. En fondu.
func regler(saison: String, hote: Node) -> void:
	var veut_neige := saison == "hiver"
	var veut_flaques := saison == "automne"
	if veut_neige == enneige and veut_flaques == mouille:
		return
	if _fondu != null and _fondu.is_valid():
		_fondu.kill()
	_fondu = hote.create_tween()
	_fondu.set_parallel(true)
	if veut_neige != enneige:
		enneige = veut_neige
		if veut_neige:
			_materiaux(true)
		_fondu.tween_method(_poser_neige, neige, 1.0 if veut_neige else 0.0, 2.5)
		if not veut_neige:
			_fondu.chain().tween_callback(_materiaux.bind(false))
	if veut_flaques != mouille:
		mouille = veut_flaques
		if veut_flaques:
			_flaques.visible = true
		_fondu.tween_property(_flaques, "modulate:a", 1.0 if veut_flaques else 0.0, 2.5)


func _poser_neige(x: float) -> void:
	neige = x
	_mat_sol.set_shader_parameter("neige", x)
	_mat_decor.set_shader_parameter("neige", x)


## Pose ou retire les shaders de neige : le sol (net et cuit), et chaque dessin fixe qui n'a pas déjà le sien.
func _materiaux(oui: bool) -> void:
	_ville.sol.material = _mat_sol if oui else null
	_ville.sol_cuit.material = _mat_sol if oui else null
	for sp in _ville.objets.get_children():
		if sp is Sprite2D and sp.has_meta("decor"):
			if oui and sp.material == null:
				sp.material = _mat_decor
			elif not oui and sp.material == _mat_decor:
				sp.material = null
	if not oui and not mouille:
		_flaques.visible = false


## Flaques le long des caniveaux : deux ou trois ronds qui se chevauchent, un reflet clair. Dans le plan de la ville
## (le nœud porte la même transformation que le sol), donc aplaties par la perspective comme le reste.
class _Flaques extends Node2D:
	var ville: Ville

	func _draw() -> void:
		var r := RandomNumberGenerator.new()
		r.seed = 1954
		var bord := Color(0.1, 0.12, 0.16, 0.5)
		var eau := Color(0.62, 0.7, 0.82, 0.7)           # le ciel gris dans l'eau
		var reflet := Color(0.93, 0.96, 1.0, 0.75)
		for v in ville.voies:
			if not ville.bordee(v):
				continue
			var a: Vector2i = v["a"]
			var b: Vector2i = v["b"]
			var selon_u := a.y == b.y
			var vo := Ville.voie(selon_u, a.y if selon_u else a.x)
			if vo["type"] in ["promenade", "rurale"]:
				continue
			var pa := Ville.noeud(a)
			var pb := Ville.noeud(b)
			for n in 3:
				if r.randf() < 0.25:
					continue
				var cote := -1.0 if r.randf() < 0.5 else 1.0
				var d: float = vo["decalage"] + cote * (vo["chaussee"] / 2.0 - r.randf_range(0.012, 0.03))
				var p := pa.lerp(pb, r.randf_range(0.12, 0.88)) + (Vector2(0, d) if selon_u else Vector2(d, 0))
				var taille := r.randf_range(0.016, 0.032)
				var le_long := Vector2(1, 0) if selon_u else Vector2(0, 1)
				var ronds := []
				for k in 3:
					ronds.append([p + le_long * (k - 1) * taille * r.randf_range(0.7, 1.1), taille * r.randf_range(0.6, 1.0)])
				for rond in ronds:                   # le bord mouillé, sombre
					draw_circle(rond[0], rond[1], bord)
				for rond in ronds:                   # l'eau, où le ciel se reflète
					draw_circle(rond[0], rond[1] * 0.74, eau)
				draw_circle(p + le_long * taille * 0.3, taille * 0.3, reflet)
