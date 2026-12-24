# 0.11a4 : les rendus de la ville, à comparer (Options). La ville — et elle seule : ni étiquettes, ni fenêtres, ni
# boutons — peut être dessinée dans une fenêtre de rendu à part, à la finesse voulue, puis posée sous l'interface par un
# shader qui la pixellise un peu et règle ses couleurs. « Original » à 100 % : rien de tout cela, le dessin direct.
# La grille de pixels est accrochée à la ville : la caméra glisse sous l'image sans que les pixels grouillent.
extends RefCounted

## Un « gros pixel » a une taille d'écran, pas un nombre de points : environ 480 lignes sur la hauteur, comme en 2001.
## (0.11a5 : en 0.11a4 il faisait toujours deux points, invisibles sur la dalle très fine de la tablette.)
const LIGNES := 480.0
const LIGNES_LOIN := 720.0
const ZOOM_FIN := 0.2

## clé -> nom, pixellisation (0 à 1), finesse imposée (0 : celle des options ; -1 : un point par gros pixel), couleurs (0 ou 1), ombres portées
const PROFILS := {
	"original": {"nom": "Original", "pixels": 0.0, "finesse": 0.0, "couleurs": 0.0, "ombres": false},
	"miniature": {"nom": "Rétro miniature", "pixels": 0.55, "finesse": 0.0, "couleurs": 1.0, "ombres": true},
	"crt": {"nom": "Écran cathodique doux", "pixels": 0.0, "finesse": -1.0, "couleurs": 1.0, "ombres": true, "crt": 0.75},
	"crt_fort": {"nom": "Écran cathodique marqué", "pixels": 0.0, "finesse": -1.0, "couleurs": 1.0, "ombres": true, "crt": 1.35},
}
const FINESSES := [1.0, 0.83, 0.75, 0.67, 0.5]
## Réglages de couleur du profil miniature : contraste, saturation, luminosité, chaleur, grain.
const COULEURS := {"contraste": 1.08, "saturation": 0.96, "luminosite": 0.98, "chaleur": 0.018, "grain": 0.012}

const SHADER := """
shader_type canvas_item;
uniform float pixels = 0.0;
uniform float couleurs = 0.0;
uniform float contraste = 1.0;
uniform float saturation = 1.0;
uniform float luminosite = 1.0;
uniform float chaleur = 0.0;
uniform float grain = 0.0;
uniform float cellule = 2.0;          // côté d'un gros pixel, en points
uniform float crt = 0.0;              // force de l'écran cathodique
uniform bool net = true;             // texel exact (plein écran ou demi-résolution) plutôt qu'interpolé
uniform vec2 ancre = vec2(0.0);      // origine de la ville dans la grille : le grain est posé sur la ville, pas sur l'écran
vec3 ligne(sampler2D tex, vec2 ps, highp vec2 p, float dx) {
	// lissé le long de la ligne, franc d'une ligne à l'autre : le faisceau du tube
	return texture(tex, vec2(p.x + dx, floor(p.y) + 0.5) * ps).rgb;
}
void fragment() {
	highp vec2 p = UV / TEXTURE_PIXEL_SIZE;
	vec4 c = texture(TEXTURE, net ? (floor(p) + 0.5) * TEXTURE_PIXEL_SIZE : UV);
	if (pixels > 0.0) {
		// la moyenne du gros pixel, en quatre lectures interpolées : préfiltré, il ne scintille pas
		highp vec2 m = (floor(p / cellule) + 0.5) * cellule;
		float e = cellule * 0.25;
		vec4 gros = (texture(TEXTURE, (m + vec2(-e, -e)) * TEXTURE_PIXEL_SIZE) + texture(TEXTURE, (m + vec2(e, -e)) * TEXTURE_PIXEL_SIZE)
				+ texture(TEXTURE, (m + vec2(-e, e)) * TEXTURE_PIXEL_SIZE) + texture(TEXTURE, (m + vec2(e, e)) * TEXTURE_PIXEL_SIZE)) * 0.25;
		c = mix(c, gros, pixels);
	}
	float fy = 0.0;
	if (crt > 0.0) {
		// trois canons mal alignés d'un quart de point, un halo autour des clairs
		float d = 0.22 * crt;
		c.rgb = vec3(ligne(TEXTURE, TEXTURE_PIXEL_SIZE, p, -d).r, ligne(TEXTURE, TEXTURE_PIXEL_SIZE, p, 0.0).g, ligne(TEXTURE, TEXTURE_PIXEL_SIZE, p, d).b);
		vec3 halo = (texture(TEXTURE, UV + vec2(1.8, 0.7) * TEXTURE_PIXEL_SIZE).rgb + texture(TEXTURE, UV + vec2(-1.8, -0.7) * TEXTURE_PIXEL_SIZE).rgb
				+ texture(TEXTURE, UV + vec2(0.7, -1.8) * TEXTURE_PIXEL_SIZE).rgb + texture(TEXTURE, UV + vec2(-0.7, 1.8) * TEXTURE_PIXEL_SIZE).rgb) * 0.25;
		c.rgb = mix(c.rgb, halo, 0.22 * crt) + max(halo - 0.55, vec3(0.0)) * 0.35 * crt;
		fy = fract(p.y) - 0.5;
	}
	if (couleurs > 0.0) {
		vec3 k = (c.rgb - 0.45) * contraste + 0.45;
		k = mix(vec3(dot(k, vec3(0.3, 0.59, 0.11))), k, saturation) * luminosite;
		k *= vec3(1.0 + chaleur, 1.0, 1.0 - chaleur * 1.4);
		highp vec2 g = mod(floor(p / (crt > 0.0 ? 1.0 : cellule)) - ancre, 512.0);
		k += (fract(sin(dot(g, vec2(12.9898, 78.233))) * 43758.5453) - 0.5) * 2.0 * grain;
		c.rgb = mix(c.rgb, clamp(k, 0.0, 1.0), couleurs);
	}
	if (crt > 0.0) {
		// lignes de balayage (plus minces dans les clairs, comme un vrai tube) et masque de phosphores rouge, vert, bleu
		float lum = dot(c.rgb, vec3(0.3, 0.59, 0.11));
		float creux = (0.42 - 0.22 * lum) * crt;
		c.rgb *= 1.0 - creux * smoothstep(0.08, 0.5, abs(fy)) + creux * 0.42;
		float t = mod(floor(FRAGCOORD.x), 3.0);
		vec3 masque = t < 1.0 ? vec3(1.0, 0.0, 0.0) : (t < 2.0 ? vec3(0.0, 1.0, 0.0) : vec3(0.0, 0.0, 1.0));
		c.rgb *= mix(vec3(1.0), masque * 3.0, 0.11 * crt);
	}
	COLOR = c;
}
"""

var carte: Control
var profil := "original"
var _fin := false
var finesse := 1.0
var fenetre: SubViewport = null
var image: TextureRect = null
var _mat: ShaderMaterial


func _init(c: Control) -> void:
	carte = c
	RenderingServer.frame_pre_draw.connect(_placer)


## Change de rendu tout de suite : ni la caméra, ni le zoom, ni la partie ne bougent.
func regler(p: String, f: float) -> void:
	if not PROFILS.has(p):
		p = "original"
	if p == profil and is_equal_approx(f, finesse) and (fenetre != null) == _a_part(p, f):
		return
	profil = p
	finesse = clampf(f, 0.4, 1.0)
	var d: Dictionary = PROFILS[p]
	carte.ville.montrer_ombres_portees(Sons.ombres)      # 0.14a2 : dans tous les rendus, au choix du joueur
	if _a_part(p, f):
		if fenetre == null:
			_ouvrir()
		_mat.set_shader_parameter("pixels", d["pixels"])
		_mat.set_shader_parameter("couleurs", d["couleurs"])
		_mat.set_shader_parameter("crt", d.get("crt", 0.0))
		var r := resolution()
		_mat.set_shader_parameter("net", r > 0.99 or d["finesse"] < 0.0)
	elif fenetre != null:
		_fermer()
	_placer()


func _a_part(p: String, f: float) -> bool:
	return p != "original" or f < 0.99


func resolution() -> float:
	var f: float = PROFILS[profil]["finesse"]
	return 1.0 / cellule() if f < 0.0 else (f if f > 0.0 else finesse)


## Côté d'un gros pixel, en points de l'écran : 2 en 1080 lignes, 3 sur la tablette (1440 lignes).
func cellule() -> float:
	var h: float = carte.get_viewport().get_final_transform().get_scale().x * carte.get_viewport_rect().size.y if carte.is_inside_tree() else 1080.0
	# 0.11a6 : en vue d'ensemble, des pixels plus fins (720 lignes) : à 480, les bâtiments devenaient des taches
	var loin: bool = carte.zoom < (ZOOM_FIN * 1.08 if _fin else ZOOM_FIN)
	_fin = loin
	return maxf(2.0, round(h / (LIGNES_LOIN if loin else LIGNES)))


func _ouvrir() -> void:
	fenetre = SubViewport.new()
	fenetre.transparent_bg = true
	fenetre.disable_3d = true
	fenetre.gui_disable_input = true
	fenetre.msaa_2d = carte.get_viewport().msaa_2d
	fenetre.render_target_update_mode = SubViewport.UPDATE_WHEN_PARENT_VISIBLE
	image = TextureRect.new()
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_SCALE
	image.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_mat = ShaderMaterial.new()
	_mat.shader = Shader.new()
	_mat.shader.code = SHADER
	for k in COULEURS:
		_mat.set_shader_parameter(k, COULEURS[k])
	image.material = _mat
	image.add_child(fenetre)
	carte.add_child(image)
	carte.move_child(image, 0)
	carte.monde.reparent(fenetre, false)
	image.texture = fenetre.get_texture()


func _fermer() -> void:
	carte.monde.reparent(carte, false)
	carte.move_child(carte.monde, 0)
	image.queue_free()
	image = null
	fenetre = null
	carte.ville.echelle_ecran = 0.0


## Juste avant chaque dessin : la ville est dessinée calée sur la grille, et l'image décalée du reste.
func _placer() -> void:
	if fenetre == null or not is_instance_valid(carte) or not carte.is_inside_tree() or carte.size.x < 10.0 or carte.size.y < 10.0:
		return
	var k: float = carte.get_viewport().get_final_transform().get_scale().x * resolution()
	var gros := cellule()
	var pas := gros if PROFILS[profil]["finesse"] >= 0.0 and PROFILS[profil]["pixels"] > 0.0 else 1.0
	_mat.set_shader_parameter("cellule", gros)
	var t := Vector2i(((carte.size * k) / pas).ceil() * pas) + Vector2i(int(pas), int(pas))
	if fenetre.size != t:
		fenetre.size = t
	var m: Vector2 = carte.monde.position * k
	var cale := (m / pas).ceil() * pas
	fenetre.canvas_transform = Transform2D(0.0, Vector2(k, k), 0.0, cale - m)
	image.position = (m - cale) / k
	image.size = Vector2(t) / k
	carte.ville.echelle_ecran = k
	_mat.set_shader_parameter("ancre", (cale / pas).floor().posmod(512.0))


## Mémoire de l'image de la ville, en mégaoctets (0 : dessin direct).
func memoire() -> float:
	return 0.0 if fenetre == null else fenetre.size.x * fenetre.size.y * 4.0 / 1048576.0
