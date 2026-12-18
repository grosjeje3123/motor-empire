extends Control
## Noms des quartiers et des usines, dessinés par-dessus la carte.

const Ville := preload("res://ville/ville.gd")
const S := preload("res://jeu/style.gd")

var essai: Node2D


func _draw() -> void:
	if essai == null or not essai.montrer_noms:
		return
	var police: Font = S.police("Bitter", 600)
	var t: Transform2D = essai.get_viewport().canvas_transform
	var v: Node2D = essai.ville
	var textes: Array = []
	for q in Ville.QUARTIERS:
		var nom: String = Ville.NOMS[q]
		if q == "touristique" and v.carte.get("type", "") != "littoral":
			nom = "Quartier touristique"
		textes.append([nom, t * v.centre_quartier(q) - Vector2(0, 40)])
	for a in v.parcelles:
		if a.get("lieu", "") == "gare_marchandises":
			textes.append(["Gare", t * v.centre_parcelle(a) - Vector2(0, 40)])
		if a.get("usage", "") == "usine_joueur":
			textes.append(["Usine Minerva", t * v.centre_parcelle(a) - Vector2(0, 70)])
		elif a.get("usage", "") == "usine_rival":
			textes.append(["Usine Montclair", t * v.centre_parcelle(a) - Vector2(0, 70)])
		elif a.get("usage", "") == "usine_rival_2":
			textes.append(["Usine Adler", t * v.centre_parcelle(a) - Vector2(0, 70)])
	var poses: Array = []
	for e in textes:
		var taille := police.get_string_size(e[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 20)
		var r := Rect2(e[1] - Vector2(taille.x / 2 + 10, 20), Vector2(taille.x + 20, 30))
		var libre := false
		while not libre:          # deux étiquettes ne se recouvrent pas : la suivante descend
			libre = true
			for autre: Rect2 in poses:
				if r.intersects(autre):
					r.position.y = autre.end.y + 4
					libre = false
		poses.append(r)
		draw_style_box(_fond(), r)
		draw_string(police, Vector2(r.position.x + 10, r.position.y + 22), e[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, S.PAPIER)


func _fond() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(S.ENCRE, 0.88)
	sb.set_corner_radius_all(5)
	return sb
