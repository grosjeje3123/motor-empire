# 0.10a6 : la fumée des cheminées d'usine, à la mesure de ce que chaque usine a produit au dernier trimestre (texte
# de GPT sur la ville vivante). Une usine arrêtée ne fume plus ; une usine qui tourne à plein fume épais. Les cheminées
# sont celles des usines en modules (ville/ville.gd, _poser_usine : visibles aux stades 2 et 3).
extends Node2D

const Ville = preload("res://ville/ville.gd")

var ville: Ville
var _t := 0.0
var _sources: Array = []             # [{"sp": Sprite2D de la cheminée, "usage": String, "force": 0 à 1}]
var _attente := 0.0


func _init(v: Ville) -> void:
	ville = v
	z_index = 0                      # 0.10a23 : posée après les bâtiments, elle passe déjà devant ; au niveau 2 elle couvrait aussi les fenêtres
	ville.add_child(self)


func _trouver() -> void:
	_sources.clear()
	for usage in ville.usines:
		for m in ville.usines[usage]:
			var sp: Sprite2D = m[0]
			if is_instance_valid(sp) and sp.texture != null and sp.texture.resource_path.ends_with("/cheminee.png"):
				_sources.append({"sp": sp, "usage": usage, "force": 0.0})


## La force de chaque fumée : l'occupation de l'usine au dernier trimestre (0 si l'entreprise a fermé).
func _regler() -> void:
	if _sources.is_empty():
		_trouver()
	for s in _sources:
		var f := 0.0
		if Jeu.en_cours() and Jeu.fondee():
			var c = Jeu.entreprise_usine(s["usage"])
			if c != null and not c.bankrupt:
				f = clampf(float(c.last.get("util", 0.0)), 0.0, 1.0)
				if Jeu.world.strike < 1.0 and c == Jeu.joueur:
					f *= Jeu.world.strike           # grève : la production ralentit, la fumée aussi
		else:
			f = 0.5                                 # écran titre et démonstration
		s["force"] = f


func avancer(delta: float, zoom: float) -> void:
	_t += delta
	_attente -= delta
	if _attente <= 0.0:
		_attente = 1.0
		_regler()
	visible = zoom >= 0.12
	if visible:
		queue_redraw()


func _draw() -> void:
	var economie: bool = Sons.economie
	for s in _sources:
		if not is_instance_valid(s["sp"]):
			continue
		var sp: Sprite2D = s["sp"]
		var f: float = s["force"]
		if not sp.visible or sp.modulate.a < 0.5 or f <= 0.02:
			continue
		# haut du fût : l'ancre du dessin (117, 458) est le coin avant au sol ; le fût finit en (55, 4) dans l'image
		var haut := sp.position + sp.scale * Vector2(62.0 if sp.flip_h else -62.0, -452.0)
		var n := int(round(4 + 8 * f)) / (2 if economie else 1)
		for k in n:
			var age := fposmod(_t * (0.18 + 0.12 * f) + float(k) / n, 1.0)
			# suie sombre à la sortie du fût, qui pâlit et s'étale en montant, poussée par le vent vers la droite
			var vent := Vector2(age * 110.0, -age * 260.0 * (0.6 + 0.5 * f)) * sp.scale.x * 1.3
			var r := (9.0 + age * 46.0 * (0.6 + f)) * sp.scale.x * 1.3
			var gris := 0.36 + 0.42 * age
			draw_circle(haut + vent, r, Color(gris, gris * 0.98, gris * 0.95, (0.55 + 0.25 * f) * pow(1.0 - age, 0.8)))
