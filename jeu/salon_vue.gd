# 0.10a13 : le Salon de l'automobile illustré (planche GPT, assets/salon/salon.png). Sur la grande estrade tournante de
# chaque stand, la voiture vedette de la marque tourne lentement sur elle-même (rendus 3D en 16 directions) ; le nom de
# la marque est peint sur le panneau du fond, avec un bandeau à sa couleur. Stand de devant : le joueur (vide s'il n'a
# pas pris le grand stand) ; puis Montclair, puis Adler.
extends Control

const S = preload("res://jeu/style.gd")
const IMAGE := "res://assets/salon/salon.png"
## Repères de GPT (outils/batiments/salon/reperes_gpt.json), pixels de l'image : panneau (coins intérieurs, dans le sens
## horaire depuis le haut à gauche), dessus de la grande estrade [centre x, centre y, largeur, hauteur].
const STANDS := [
	{"panneau": [Vector2(185, 600), Vector2(421, 517), Vector2(421, 589), Vector2(185, 678)], "estrade": [379.0, 726.0, 212.0, 103.0]},
	{"panneau": [Vector2(611, 400), Vector2(819, 331), Vector2(819, 395), Vector2(611, 469)], "estrade": [786.0, 512.0, 191.0, 86.0]},
	{"panneau": [Vector2(1026, 230), Vector2(1197, 174), Vector2(1197, 229), Vector2(1026, 289)], "estrade": [1174.0, 329.0, 163.0, 71.0]},
]
const LARGEUR_BERLINE := 362.0       # largeur à l'écran d'une berline de trois quarts dans les planches 3D (82 px/m)

var exposants: Array = []            # par stand : {} (vide) ou {"nom", "couleur", "chemin", "materiau", "fiche"}
var _scene: Node2D
var _voitures: Array = []
var _t := 0.0


func _init(liste: Array, hauteur: float) -> void:
	exposants = liste
	var tex: Texture2D = load(IMAGE)
	var f := hauteur / tex.get_height()
	custom_minimum_size = Vector2(tex.get_width(), tex.get_height()) * f
	clip_contents = true
	_scene = Node2D.new()
	_scene.scale = Vector2.ONE * f
	add_child(_scene)
	var fond := Sprite2D.new()
	fond.texture = tex
	fond.centered = false
	fond.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_scene.add_child(fond)
	var panneaux := _Panneaux.new()
	panneaux.vue = self
	_scene.add_child(panneaux)
	for k in mini(exposants.size(), STANDS.size()):
		var e: Dictionary = exposants[k]
		if e.is_empty():
			continue
		var est: Array = STANDS[k]["estrade"]
		var sp := Sprite2D.new()
		var rendu: String = "res://assets/voitures3d/" + String(e["chemin"]).get_file()
		if ResourceLoader.exists(rendu):
			sp.texture = load(rendu)
			sp.hframes = 4
			sp.vframes = 4
		else:
			sp.texture = load(e["chemin"])
		sp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		sp.scale = Vector2.ONE * 1.15 * est[2] / LARGEUR_BERLINE
		sp.position = Vector2(est[0], est[1] - est[3] * 0.22)
		if e.get("materiau") != null:
			sp.material = e["materiau"]
		_scene.add_child(sp)
		_voitures.append([sp, k * 5])
		# survol : ce qu'est la voiture
		var zone := Control.new()
		zone.position = (Vector2(est[0], est[1]) - Vector2(est[2] * 0.55, est[3] * 1.4)) * f
		zone.size = Vector2(est[2] * 1.1, est[3] * 1.9) * f
		zone.tooltip_text = String(e["fiche"])
		zone.mouse_filter = Control.MOUSE_FILTER_PASS
		add_child(zone)


func _process(delta: float) -> void:
	_t += delta
	for v in _voitures:
		var sp: Sprite2D = v[0]
		if sp.hframes > 1:
			sp.frame = (int(_t / 0.45) + int(v[1])) % 16       # le plateau tourne : un seizième de tour toutes les 0,45 s


class _Panneaux:
	extends Node2D
	var vue

	func _draw() -> void:
		var f := S.police("Bitter", 700)
		for k in mini(vue.exposants.size(), vue.STANDS.size()):
			var e: Dictionary = vue.exposants[k]
			if e.is_empty():
				continue
			var pn: Array = vue.STANDS[k]["panneau"]
			var W := 400.0
			var H := 120.0
			var tl: Vector2 = pn[0]
			var x_axe: Vector2 = (Vector2(pn[1]) - tl) / W
			var y_axe: Vector2 = (Vector2(pn[3]) - tl) / H
			draw_set_transform_matrix(Transform2D(x_axe, y_axe, tl))
			var col: Color = e["couleur"]
			draw_rect(Rect2(0, H * 0.8, W, H * 0.2), col)
			var nom: String = String(e["nom"]).to_upper()
			var taille := 64
			var larg := f.get_string_size(nom, HORIZONTAL_ALIGNMENT_LEFT, -1, taille).x
			while larg > W * 0.86 and taille > 24:
				taille -= 4
				larg = f.get_string_size(nom, HORIZONTAL_ALIGNMENT_LEFT, -1, taille).x
			draw_string(f, Vector2((W - larg) / 2.0, H * 0.62), nom, HORIZONTAL_ALIGNMENT_LEFT, -1, taille, col.darkened(0.25))
		draw_set_transform_matrix(Transform2D.IDENTITY)
