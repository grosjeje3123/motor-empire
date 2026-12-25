# Ce que la saison laisse sur la ville (0.9a5) : en hiver la neige tient au sol et sur le haut des toits, des arbres
# et du mobilier ; en automne des flaques restent le long des caniveaux. Le sol est blanchi par un shader (moins sur
# la chaussée sombre, où les voitures la chassent) ; le haut de chaque dessin fixe aussi, sur une bande qui suit sa
# silhouette. Les flaques sont dessinées une fois, dans le plan de la ville.
extends RefCounted

const Ville = preload("res://ville/ville.gd")

const SHADER_SOL := """
shader_type canvas_item;
uniform float neige = 0.0;
uniform float froid = 0.0;
uniform sampler2D masque : hint_default_black, filter_linear_mipmap;
uniform float bitume = 0.0;
uniform vec3 r1 = vec3(1.0);
uniform vec3 r2 = vec3(1.0);
uniform vec3 r3 = vec3(1.0);
void fragment() {
	vec4 c = COLOR;
	vec2 mq = texture(masque, UV).rg;
	if (mq.y > 0.2) {                                             // 0.15a7 : la rue pavée, une fois goudronnée
		float tour = clamp((mq.y - 0.25) / 0.75, 0.0, 1.0) * 0.86;
		c.rgb *= mix(vec3(1.0), vec3(0.714, 0.728, 0.751), smoothstep(tour, tour + 0.14, bitume));
	}
	float g = mq.x * 3.0;                        // 0.10a22 : les cultures de la saison
	c.rgb *= g < 1.0 ? mix(vec3(1.0), r1, g) : (g < 2.0 ? mix(r1, r2, g - 1.0) : mix(r2, r3, g - 2.0));
	float lum = dot(c.rgb, vec3(0.3, 0.59, 0.11));
	float k = min(0.94, neige * (0.42 + 0.5 * smoothstep(0.3, 0.6, lum)) + froid * 0.17);
	k *= 1.0 - smoothstep(0.03, 0.12, c.b - max(c.r, c.g));      // pas sur l'eau : la mer ne gèle pas
	COLOR.rgb = mix(c.rgb, vec3(0.93, 0.95, 0.99), k);
}
"""

const SHADER_DECOR := """
shader_type canvas_item;
uniform float neige = 0.0;
uniform float epaisseur = 42.0;
uniform float froid = 0.0;
void fragment() {
	vec4 c = COLOR;
	if (c.a > 0.05 && neige > 0.0) {
		// 0.10a18 : deux lectures de la texture au lieu de cinq (la neige des toits coûtait cher aux tablettes).
		// Vide à 0,6 de l'épaisseur au-dessus : couche franche ; vide seulement à 1 : bord adouci.
		float ep = epaisseur * (1.0 + 0.9 * froid) * TEXTURE_PIXEL_SIZE.y;
		float y1 = UV.y - ep * 0.6;
		float k = 0.0;
		if (y1 < 0.0 || texture(TEXTURE, vec2(UV.x, y1)).a < 0.5) {
			k = 0.93;
		} else {
			float y2 = UV.y - ep;
			if (y2 < 0.0 || texture(TEXTURE, vec2(UV.x, y2)).a < 0.5) {
				k = 0.5;
			}
		}
		COLOR.rgb = mix(c.rgb, vec3(0.95, 0.97, 1.0), k * neige);
	}
}
"""

## Feuillages : chaque arbre porte un numéro (dans le vert de sa couleur propre) qui lui choisit une teinte dans la
## palette de la saison ; d'une saison à l'autre, les arbres changent l'un après l'autre (« avance » de 0 à 1), pas
## tous ensemble. Le tronc et les ombres gardent leur dessin. La neige d'hiver se pose comme sur les autres dessins.
const SHADER_ARBRE := """
shader_type canvas_item;
uniform vec3 p0 = vec3(0.3, 0.45, 0.25);
uniform vec3 p1 = vec3(0.3, 0.45, 0.25);
uniform vec3 p2 = vec3(0.3, 0.45, 0.25);
uniform vec3 p3 = vec3(0.3, 0.45, 0.25);
uniform vec3 q0 = vec3(0.3, 0.45, 0.25);
uniform vec3 q1 = vec3(0.3, 0.45, 0.25);
uniform vec3 q2 = vec3(0.3, 0.45, 0.25);
uniform vec3 q3 = vec3(0.3, 0.45, 0.25);
uniform float force_p = 0.0;
uniform float force_q = 0.0;
uniform float avance = 1.0;
uniform float neige = 0.0;
uniform float epaisseur = 42.0;
uniform float froid = 0.0;
uniform float limite_nu = 2.0;       // 0.11a6 : plus bas encore, passants et mobilier : l'image telle quelle, sans neige
uniform float limite = 1.0;          // 0.11a4 : dans l'atlas de loin, les feuillages sont au-dessus de cette hauteur
varying vec4 v;
void vertex() {
	v = COLOR;
}
void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	vec3 lumiere = vec3(v.r, 0.5 * (v.r + v.b), v.b);            // la lumière de la saison, venue des parents
	float id = clamp(v.g / max(lumiere.g, 0.001), 0.0, 1.0);
	vec3 cp = id < 0.3 ? p0 : (id < 0.6 ? p1 : (id < 0.85 ? p2 : p3));
	vec3 cq = id < 0.3 ? q0 : (id < 0.6 ? q1 : (id < 0.85 ? q2 : q3));
	float t = clamp(avance * 2.0 - fract(id * 7.31), 0.0, 1.0);
	float feuille = smoothstep(0.02, 0.1, tex.g - max(tex.r, tex.b));
	float lum = dot(tex.rgb, vec3(0.3, 0.59, 0.11)) / 0.27;
	vec3 vp = mix(tex.rgb, min(cp * lum, vec3(1.0)), force_p);
	vec3 vq = mix(tex.rgb, min(cq * lum, vec3(1.0)), force_q);
	vec3 c = mix(tex.rgb, mix(vq, vp, t), feuille) * lumiere;
	float gel = 1.0;
	if (UV.y > limite) {                                         // un bâtiment : ses couleurs, la neige des toits
		c = tex.rgb * v.rgb;
		gel = 1.0 + 0.9 * froid;
	}
	if (tex.a > 0.05 && neige > 0.0 && UV.y < limite_nu) {
		float ep = epaisseur * gel * TEXTURE_PIXEL_SIZE.y;      // deux lectures au lieu de cinq (0.10a18), comme SHADER_DECOR
		float y1 = UV.y - ep * 0.6;
		float k = 0.0;
		if (y1 < 0.0 || texture(TEXTURE, vec2(UV.x, y1)).a < 0.5) {
			k = 0.93;
		} else {
			float y2 = UV.y - ep;
			if (y2 < 0.0 || texture(TEXTURE, vec2(UV.x, y2)).a < 0.5) {
				k = 0.5;
			}
		}
		c = mix(c, vec3(0.95, 0.97, 1.0), k * neige);
	}
	COLOR = vec4(c, tex.a * v.a);
}
"""

## Palette des feuillages par saison (quatre teintes ; la quatrième va à un arbre sur sept) et force de la teinte.
const FEUILLAGES := {
	"printemps": [[Color(0.42, 0.6, 0.3), Color(0.38, 0.56, 0.28), Color(0.47, 0.62, 0.32), Color(0.9, 0.78, 0.82)], 0.72],      # vert tendre, quelques arbres en fleurs
	"automne": [[Color(0.86, 0.66, 0.18), Color(0.82, 0.44, 0.14), Color(0.6, 0.26, 0.13), Color(0.36, 0.46, 0.24)], 0.92],      # jaune, orange, rouille, et ceux qui restent verts
	"hiver": [[Color(0.34, 0.36, 0.3), Color(0.3, 0.33, 0.28), Color(0.38, 0.37, 0.31), Color(0.33, 0.35, 0.29)], 0.75],          # terne, sous la neige
}

var arbres := 0                      # nombre d'arbres et de bosquets teintés
var _mat_arbre: ShaderMaterial
var _sprites_arbres: Array = []
var economie := false                # mode économie : ni teinte des arbres ni neige sur les toits
var _palette: Array = [[Color(0.3, 0.45, 0.25), Color(0.3, 0.45, 0.25), Color(0.3, 0.45, 0.25), Color(0.3, 0.45, 0.25)], 0.0]
var _fondu_arbres: Tween
var feuillage := ""                  # saison des feuillages montrée
var _cultures := "?"                 # saison des champs montrée
var _ville: Ville
var _mat_sol: ShaderMaterial
var _mat_decor: ShaderMaterial
var _flaques: Node2D
var _fondu: Tween
var neige := 0.0                     # 0 : rien ; 1 : la neige tient
var enneige := false
var froid := 0.0                     # 0.9a6 : 0, ou 1 pendant le grand froid de l'hiver 1954
var gele := false
var _fondu_froid: Tween
var mouille := false


func _init(ville: Ville) -> void:
	_ville = ville
	ville.sol_pret.connect(func(): _mat_sol.set_shader_parameter("masque", _ville.masque_champs))
	var s1 := Shader.new()
	s1.code = SHADER_SOL
	_mat_sol = ShaderMaterial.new()
	_mat_sol.shader = s1
	ville.sol_cuit.material = _mat_sol
	if ville.masque_champs != null:
		_mat_sol.set_shader_parameter("masque", ville.masque_champs)
	var s2 := Shader.new()
	s2.code = SHADER_DECOR
	_mat_decor = ShaderMaterial.new()
	_mat_decor.shader = s2
	var s3 := Shader.new()
	s3.code = SHADER_ARBRE
	_mat_arbre = ShaderMaterial.new()
	_mat_arbre.shader = s3
	var r := RandomNumberGenerator.new()
	r.seed = 1953
	for sp in ville.objets.get_children():
		if sp is Sprite2D and sp.has_meta("decor") and sp.material == null and sp.texture != null:
			var chemin: String = sp.texture.resource_path
			if "arbre_" in chemin or "bosquet_" in chemin:
				sp.material = _mat_arbre
				sp.modulate = Color(1.0, r.randf(), 1.0)          # le numéro de l'arbre, lu par le shader
				arbres += 1
				_sprites_arbres.append(sp)
	if ville.echelles != null:
		ville.echelles.materiau = _mat_arbre
		ville.echelles.connues = [_mat_arbre, _mat_decor]
		ville.echelles.matieres()
	_flaques = _Flaques.new()
	_flaques.ville = ville
	_flaques.transform = ville.sol.transform
	_flaques.visible = false
	_flaques.modulate = Color(1, 1, 1, 0)
	ville.add_child(_flaques)
	ville.move_child(_flaques, ville.objets.get_index())


## 0.15a7 : les rues pavées qu'on goudronne, de 1953 à 1967 ; `an` avec ses décimales.
var _bitume := -1.0

func regler_bitume(an: float) -> void:
	var x := snappedf(clampf((an - 1953.0) / 14.0, 0.0, 1.0), 0.005)
	if x == _bitume:
		return
	_bitume = x
	_ville.sol.regler_bitume(x)
	_mat_sol.set_shader_parameter("bitume", x)


## Met la ville à la saison : "hiver" pose la neige, "automne" les flaques, le reste les retire. En fondu.
func regler(saison: String, hote: Node, grand_froid := false) -> void:
	_feuillages(saison, hote)
	if saison != _cultures:
		_cultures = saison
		_ville.sol.regler_saison(saison)
		var r: Array = _ville.sol.rapports(saison)
		for k in 3:
			_mat_sol.set_shader_parameter("r%d" % (k + 1), r[k])
	var veut_froid := grand_froid and saison == "hiver"
	if veut_froid != gele:               # hiver 1954 : la couche s'épaissit sur les toits, les rues disparaissent
		gele = veut_froid
		if _fondu_froid != null and _fondu_froid.is_valid():
			_fondu_froid.kill()
		_fondu_froid = hote.create_tween()
		_fondu_froid.tween_method(_poser_froid, froid, 1.0 if veut_froid else 0.0, 7.0)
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
		_fondu.tween_method(_poser_neige, neige, 1.0 if veut_neige else 0.0, 7.0)
		if not veut_neige:
			_fondu.chain().tween_callback(_materiaux.bind(false))
	if veut_flaques != mouille:
		mouille = veut_flaques
		if veut_flaques:
			_flaques.visible = true
		_fondu.tween_property(_flaques, "modulate:a", 1.0 if veut_flaques else 0.0, 7.0)


## Passe les feuillages à la palette de la saison, arbre après arbre, en seize secondes.
func _feuillages(saison: String, hote: Node) -> void:
	if saison == feuillage:
		return
	feuillage = saison
	if _fondu_arbres != null and _fondu_arbres.is_valid():
		_fondu_arbres.kill()
	for i in 4:
		_mat_arbre.set_shader_parameter("q%d" % i, _palette[0][i])
	_mat_arbre.set_shader_parameter("force_q", _palette[1])
	_palette = FEUILLAGES.get(saison, [_palette[0], 0.0])        # été, ou saisons coupées : le dessin d'origine
	for i in 4:
		_mat_arbre.set_shader_parameter("p%d" % i, _palette[0][i])
	_mat_arbre.set_shader_parameter("force_p", _palette[1])
	_mat_arbre.set_shader_parameter("avance", 0.0)
	_fondu_arbres = hote.create_tween()
	_fondu_arbres.tween_method(func(x): _mat_arbre.set_shader_parameter("avance", x), 0.0, 1.0, 16.0)


func _poser_froid(x: float) -> void:
	froid = x
	_mat_sol.set_shader_parameter("froid", x)
	_mat_decor.set_shader_parameter("froid", x)
	_mat_arbre.set_shader_parameter("froid", x)
	_ville.sol.regler_neige(neige, froid)


func _poser_neige(x: float) -> void:
	neige = x
	_mat_arbre.set_shader_parameter("neige", x)
	_mat_sol.set_shader_parameter("neige", x)
	_mat_decor.set_shader_parameter("neige", x)
	_ville.sol.regler_neige(neige, froid)


## Mode économie : les arbres perdent leur shader de saison, les toits leur neige (le sol garde la sienne).
func economiser(oui: bool) -> void:
	if oui == economie:
		return
	economie = oui
	for sp in _sprites_arbres:
		sp.material = null if oui else _mat_arbre
		if oui:
			sp.modulate = Color.WHITE
	for sp in _ville.objets.get_children():
		if sp is Sprite2D and sp.has_meta("decor") and oui and sp.material == _mat_decor:
			sp.material = null
	if not oui and enneige:
		_materiaux(true)
	if _ville.echelles != null:
		_ville.echelles.economie = oui
		_ville.echelles.matieres()


## Pose ou retire les shaders de neige : le sol (net et cuit), et chaque dessin fixe qui n'a pas déjà le sien.
func _materiaux(oui: bool) -> void:
	_ville.sol.enneige = oui                 # le sol de la ville porte sa neige dans son propre shader (0.10a18)
	for sp in _ville.objets.get_children():
		if sp is Sprite2D and sp.has_meta("decor"):
			if oui and sp.material == null and not economie:
				sp.material = _mat_decor
			elif not oui and sp.material == _mat_decor:
				sp.material = null
	if _ville.echelles != null:
		_ville.echelles.matieres()
	if not oui and not mouille:
		_flaques.visible = false


## Flaques le long des caniveaux : deux ou trois ronds qui se chevauchent, un reflet clair. Dans le plan de la ville
## (le nœud porte la même transformation que le sol), donc aplaties par la perspective comme le reste.
class _Flaques extends "res://ville/dessin_fige.gd":
	## 0.10a18 : dessinées une fois dans un maillage (des milliers de ronds : l'automne faisait ramer les tablettes)
	var ville: Ville

	func _init() -> void:
		cotes_cercle = 14

	func _formes() -> void:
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
					_d_circle(rond[0], rond[1], bord)
				for rond in ronds:                   # l'eau, où le ciel se reflète
					_d_circle(rond[0], rond[1] * 0.74, eau)
				_d_circle(p + le_long * taille * 0.3, taille * 0.3, reflet)
