# Fenêtre « Direction », onglet « Votre équipe » (0.12a1) : ceux qui travaillent pour vous, vos conseils, ceux de la
# ville, et ce que chacun vous dirait aujourd'hui. C'était le bouton « Équipe » de la barre ; le contenu est le même
# (principal.gd, corps_annuaire).
extends PanelContainer

const S = preload("res://jeu/style.gd")
const U = preload("res://jeu/ui.gd")

var corps: VBoxContainer


func _ready() -> void:
	add_theme_stylebox_override("panel", S.boite(S.PAPIER_CLAIR, S.BORD, 0, 0, 18))
	corps = U.vbox(10)
	add_child(U.defilant(corps))
	Jeu.change.connect(rafraichir)
	rafraichir()


func rafraichir() -> void:
	if not is_inside_tree() or not is_visible_in_tree() or not Jeu.en_cours():
		return
	var p = get_tree().get_first_node_in_group("principal")
	if p == null:
		return
	U.vider(corps)
	corps.add_child(U.texte("[i]Ce que chacun vous dirait aujourd'hui, d'après la situation de l'entreprise et de la ville.[/i]", 15))
	corps.add_child(p.corps_annuaire(3))
