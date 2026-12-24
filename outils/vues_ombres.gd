# Captures des ombres (0.14a2) : le même cadrage aux quatre saisons, avec et sans les ombres, et les chiffres de la
# cuisson (nombre d'ombres, taille de la texture, appels de dessin).
#   xvfb-run godot --path . --rendering-driver opengl3 --resolution 1920x1200 -s res://outils/vues_ombres.gd -- /tmp/dossier [quartier] [zoom]
extends SceneTree
const E = preload("res://moteur/moteur.gd")


func _initialize() -> void:
	_essai.call_deferred()


func _photo(nom: String) -> void:
	for i in 12:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0] + "/" + nom + ".png")


func _essai() -> void:
	var a := OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(a[0])
	var p = load("res://jeu/principal.tscn").instantiate()
	root.add_child(p)
	p.ville_vive = true
	var jeu = root.get_node("Jeu")
	var sons = root.get_node("Sons")
	sons.guide = false
	sons.saisons = true
	sons.ombres = true
	for i in 30:
		await process_frame
	p.fermer_fenetres()
	p._fondation_usine()
	jeu.nouvelle_partie("Minerva", 7)
	p._fondation_quartiers()
	var ecran = p.ecrans["ville"]
	ecran.choisir_terrain(E.free_lots(jeu.world, "centre")[0])
	ecran.choisir_terrain(E.free_lots(jeu.world, "residentiel")[0])
	jeu.commande({"cmd": "found", "capacity": 200, "dealers": ecran.choisis.duplicate(), "lots": ecran.lots_choisis.duplicate()})
	ecran.mode_fondation = false
	jeu.commande({"cmd": "design_model", "name": "Familiale", "body": "break", "engine": "4s", "finish": "eco", "price": 6040, "immediate": true})
	p.debut_partie()
	p.fermer_fenetres()
	p.vitesse = 0
	p.contempler(true)
	var carte = ecran.carte
	var ville = carte.ville
	var quartier: String = a[1] if a.size() > 1 else "ouvrier"
	var zoom: float = float(a[2]) if a.size() > 2 else 0.7
	if quartier == "ville":                # toute la ville, puis un plan moyen : les ombres de loin, celles des nuages
		for t in [[22, "ete"], [20, "hiver"]]:
			jeu.world.t = t[0]
			p._maj()
			jeu.change.emit()
			carte.ajuster()
			await create_timer(9.0).timeout
			print("VILLE ", t[1], " zoom ", snappedf(carte.zoom, 0.001), " appels ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), " ms ", ville.portees_ms)
			await _photo("ville_" + t[1])
			carte.viser_quartier("residentiel", 0.3)
			await create_timer(2.0).timeout
			await _photo("moyen_" + t[1])
		quit()
		return
	for t in [[21, "1_printemps"], [22, "2_ete"], [23, "3_automne"], [20, "4_hiver"]]:
		jeu.world.t = t[0]
		jeu.mois = 1
		p._maj()
		jeu.change.emit()
		carte.viser_quartier(quartier, zoom)
		await create_timer(9.0).timeout
		print("OMBRES ", t[1], " saison ", carte.saison, " soleil ", ville.soleil, " force ", snappedf(ville.force_portees, 0.01), " cuissons ", ville.portees_cuites,
				" ombres ", ville.portees_comptees, " texture ", ville.ombre_portee.texture.get_size() if ville.ombre_portee.texture else Vector2.ZERO,
				" appels ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), " nuages ", snappedf(carte._nuages.force, 0.01), " ms ", ville.portees_ms)
		await _photo(t[1])
		if ville.ombre_portee.texture != null and a.size() > 3:           # la texture cuite elle-même, pour la voir
			ville.ombre_portee.texture.get_image().save_png(a[0] + "/" + t[1] + "_texture.png")
		if t[1] in ["1_printemps", "2_ete"]:
			sons.ombres = false
			await create_timer(4.5).timeout
			print("SANS   ", t[1], " appels ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
			await _photo(t[1] + "_sans")
			sons.ombres = true
			await create_timer(0.5).timeout
	quit()
