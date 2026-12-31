# 0.18a3 : les deux photos de presse des crises, prises en ville : la queue devant une concession, le casino.
#   xvfb-run … -s res://outils/vues_crises.gd -- <dossier>, puis python3 -I outils/presse/ville.py <dossier>
extends "res://tests/test_interface_18a1.gd"


func _essai() -> void:
	D.charger()
	jeu = root.get_node("Jeu")
	root.get_node("Sons").guide = false
	p = load("res://jeu/principal.tscn").instantiate()
	root.add_child(p)
	p.ville_vive = true
	await _attendre(20)
	await _fonder("cote_07")
	var riv = jeu.world.companies.filter(func(c): return c.name == "Montclair")[0]
	await _au(50, 1)
	riv.crises = [{"type": "vice", "t": 50, "modele": riv.active_models()[0].name, "corps": riv.active_models()[0].spec.body}]
	jeu.change.emit()
	p.contempler(true)
	p._sortie_contemplation.visible = false
	carte.calque.visible = false
	await _passer(4.0)
	var queue: Array = carte.ville.objets.get_children().filter(func(s): return s.has_meta("panne") and not s.is_queued_for_deletion())
	carte.viser(queue[3].position + Vector2(20, -70), 2.7)
	await create_timer(3.0).timeout
	for n in carte.ville.objets.find_children("*", "Node2D", true, false):      # l'enseigne reste muette : la photo sert à toutes les marques
		if "demi_l" in n and "texte" in n:
			n.texte = ""
			n.queue_redraw()
	await _attendre(4)
	await _photo("photo_vice")
	var v = carte.ville
	var cas := Vector2.ZERO
	for s in v.objets.get_children():
		if s is Sprite2D and s.texture != null and "casino" in s.texture.resource_path:
			cas = s.position
	print("casino ", cas)
	carte.viser(cas + Vector2(0, -60), 2.4)
	await create_timer(3.0).timeout
	await _photo("photo_scandale")
	print("TOUT BON")
	quit()
