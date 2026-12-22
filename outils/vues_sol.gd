# Le sol de la ville seul (sans bâtiments ni passants), à plusieurs zooms et sous la neige : pour comparer deux rendus.
#   xvfb-run godot --path . --rendering-driver opengl3 --resolution 1920x1080 -s res://outils/vues_sol.gd -- /tmp/dossier
extends SceneTree
const E = preload("res://moteur/moteur.gd")


func _initialize() -> void:
	_essai.call_deferred()


func _essai() -> void:
	var dossier: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(dossier)
	var p = load("res://jeu/principal.tscn").instantiate()
	root.add_child(p)
	p.ville_vive = true
	var jeu = root.get_node("Jeu")
	root.get_node("Sons").guide = false
	root.get_node("Sons").saisons = false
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
	var carte = ecran.carte
	for c in carte.ville.get_children():
		if c is CanvasItem and c != carte.ville.sol and c != carte.ville.sol_cuit:
			c.visible = false
	carte.calque.visible = false
	carte.meteo.visible = false
	p.barre.visible = false
	p.barre_bas.visible = false
	var centre: Vector2 = carte.ville.centre_parcelle(carte.ville.parcelle(jeu.lot_de(jeu.joueur, jeu.joueur.dealers[0])))
	var t0 := Time.get_ticks_usec()
	for v in [["proche", 1.0, Vector2.ZERO], ["moyen", 0.45, Vector2.ZERO], ["mer", 0.6, Vector2(2600, 900)], ["loin", 0.12, Vector2.ZERO]]:
		carte.viser(centre + v[2], v[1])
		for i in 8:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(dossier + "/sol_%s.png" % v[0])
	carte._sol_saison._materiaux(true)
	carte._sol_saison._poser_neige(1.0)
	carte.viser(centre, 0.45)
	for i in 8:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(dossier + "/sol_neige.png")
	print("captures faites, sol : %d appels" % Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	quit()
