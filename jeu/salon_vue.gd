# 0.10a13 : le Salon de l'automobile illustré (planche GPT, assets/salon/salon.png). Sur la grande estrade tournante de
# chaque stand, la voiture vedette de la marque, immobile de trois quarts avant (0.15a3 : elle tournait par seizièmes de
# tour, saccadés ; rendus 3D en 16 directions) ; le nom de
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
## 0.16a2 : à partir de 1962, le Salon se tient porte de Versailles (image GPT de 1970, repères dans
## outils/batiments/salon/reperes_1970.json, largeurs mesurées sur l'image).
const IMAGE_70 := "res://assets/salon/salon_1970.png"
const STANDS_70 := [
	{"panneau": [Vector2(164, 598), Vector2(417, 509), Vector2(417, 587), Vector2(164, 681)], "estrade": [373.0, 727.0, 217.0, 102.0]},
	{"panneau": [Vector2(596, 400), Vector2(814, 325), Vector2(814, 393), Vector2(596, 471)], "estrade": [782.0, 515.0, 194.0, 86.0]},
	{"panneau": [Vector2(1016, 231), Vector2(1204, 169), Vector2(1204, 228), Vector2(1016, 292)], "estrade": [1174.0, 332.0, 164.0, 70.0]},
]
const LARGEUR_BERLINE := 362.0       # largeur à l'écran d'une berline de trois quarts dans les planches 3D (82 px/m)

var exposants: Array = []            # par stand : {} (vide) ou {"nom", "couleur", "chemin", "materiau", "fiche"}
var stands: Array = STANDS
var _scene: Node2D
var _voitures: Array = []
const VUE := 4                       # le rendu de trois quarts avant, tourné vers le bas à gauche, face à l'allée


func _init(liste: Array, hauteur: float, annee := 1955) -> void:
	exposants = liste
	if annee >= 1962 and ResourceLoader.exists(IMAGE_70):
		stands = STANDS_70
	var tex: Texture2D = load(IMAGE_70 if stands == STANDS_70 else IMAGE)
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
	for k in mini(exposants.size(), stands.size()):
		var e: Dictionary = exposants[k]
		if e.is_empty():
			continue
		var est: Array = stands[k]["estrade"]
		var sp := Sprite2D.new()
		var gv: Dictionary = Jeu.grande_vue(String(e["chemin"]).get_file().get_basename(), VUE)
		var px := 82.0
		if not gv.is_empty():
			sp.texture = gv["tex"]
			sp.region_enabled = true
			sp.region_rect = gv["case"]
			px = gv["echelle"]
		else:
			sp.texture = load(e["chemin"])
		sp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		sp.scale = Vector2.ONE * 1.15 * est[2] / LARGEUR_BERLINE * 82.0 / px
		sp.position = Vector2(est[0], est[1] - est[3] * 0.22)
		if e.get("materiau") != null:
			sp.material = e["materiau"]
		_scene.add_child(sp)
		_voitures.append(sp)
		# survol : ce qu'est la voiture
		var zone := Control.new()
		zone.position = (Vector2(est[0], est[1]) - Vector2(est[2] * 0.55, est[3] * 1.4)) * f
		zone.size = Vector2(est[2] * 1.1, est[3] * 1.9) * f
		zone.tooltip_text = String(e["fiche"])
		zone.mouse_filter = Control.MOUSE_FILTER_PASS
		add_child(zone)


class _Panneaux:
	extends Node2D
	var vue

	func _draw() -> void:
		var f := S.police("Bitter", 700)
		for k in mini(vue.exposants.size(), vue.stands.size()):
			var e: Dictionary = vue.exposants[k]
			if e.is_empty():
				continue
			var pn: Array = vue.stands[k]["panneau"]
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
