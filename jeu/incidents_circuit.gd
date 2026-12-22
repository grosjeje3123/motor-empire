# 0.10a12 : bouffées de fumée et de poussière des incidents d'essai au circuit (jeu/carte.gd, _rouler_essais) :
# fumée grise d'un moteur en panne, poussière d'un tête-à-queue dans l'herbe. Au-dessus des dessins de la ville.
extends Node2D

var _bouffees: Array = []          # [{p, age, vie, couleur, taille, vent}]


func _init(parent: Node) -> void:
	z_index = 0          # 0.10a23 : au niveau 2, le dessin passait par-dessus les fenêtres
	parent.add_child(self)


func emettre(p: Vector2, couleur: Color, taille: float, vie: float, vent: Vector2) -> void:
	if _bouffees.size() < 160:
		_bouffees.append({"p": p, "age": 0.0, "vie": vie, "couleur": couleur, "taille": taille, "vent": vent})


func avancer(delta: float) -> void:
	for i in range(_bouffees.size() - 1, -1, -1):
		var b: Dictionary = _bouffees[i]
		b["age"] += delta
		if b["age"] >= b["vie"]:
			_bouffees.remove_at(i)
	if not _bouffees.is_empty() or get_meta("trace", false):
		set_meta("trace", not _bouffees.is_empty())
		queue_redraw()


func actives() -> int:
	return _bouffees.size()


func _draw() -> void:
	for b in _bouffees:
		var f: float = b["age"] / b["vie"]
		var c: Color = b["couleur"]
		var p: Vector2 = b["p"] + b["vent"] * b["age"]
		draw_circle(p, b["taille"] * (0.5 + 1.6 * f), Color(c.lightened(0.35 * f), c.a * pow(1.0 - f, 1.2)))
