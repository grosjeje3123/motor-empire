# 0.15a7 : les écrans nouveaux en grand texte (tablette) : la fondation et ses défis, l'étranger, les banques, les décisions.
#   xvfb-run godot --path . --script res://outils/vues_015a7.gd -- <dossier>
extends SceneTree
func _init() -> void:
	_go.call_deferred()
func _photo(dos: String, n: String) -> void:
	for i in 12:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [dos, n])
func _meta(n: Node, cle: String, v) -> Node:
	for x in n.find_children("*", "", true, false):
		if x.has_meta(cle) and x.get_meta(cle) == v:
			return x
	return null
func _go() -> void:
	var jeu = root.get_node("Jeu")
	var dos: String = OS.get_cmdline_user_args()[0]
	load("res://jeu/style.gd").echelle_texte = 1.15
	root.get_node("Sons").guide = false
	var p = load("res://jeu/principal.tscn").instantiate()
	root.add_child(p)
	for i in 30:
		await process_frame
	p._fondation_usine()
	await _photo(dos, "a_fondation")
	var b = _meta(p.calque_fenetres, "duree", 0)
	b.button_pressed = true
	b.pressed.emit()
	await _photo(dos, "b_defis")
	jeu.regler_defi("")
	jeu.regler_duree(1975)
	jeu.nouvelle_partie("Minerva", 7)
	var E = load("res://moteur/moteur.gd")
	jeu.commande({"cmd": "found", "capacity": 300, "dealers": ["residentiel", "centre"], "lots": {"residentiel": E.free_lots(jeu.world, "residentiel")[0], "centre": E.free_lots(jeu.world, "centre")[0]}})
	jeu.commande({"cmd": "design_model", "name": "Minerva Une", "body": "berline", "engine": "4s", "finish": "std", "price": 6900, "immediate": true})
	p.fermer_fenetres()
	p.etape = "jeu"
	jeu.joueur.cash = 6000000.0
	for i in 5:
		jeu.trimestre_suivant()
	jeu.commande({"cmd": "agence_ouvrir", "pays": "belgique"})
	for i in 5:
		jeu.trimestre_suivant()
	p.fermer_fenetres()
	p.aller("etranger")
	await _photo(dos, "c_etranger")
	p.aller("finances")
	await _photo(dos, "d_finances")
	jeu.world.t = 73
	jeu.joueur.cash = 6000000.0
	p.fermer_fenetres()
	p.aller("ville")
	p.carrefour()
	await _photo(dos, "e_mai68")
	p.fermer_fenetres()
	p.aller("production")
	p.ecrans["production"].section = "chaine"
	p.ecrans["production"].rafraichir()
	await _photo(dos, "f_chaine")
	quit()
