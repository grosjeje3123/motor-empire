# Les cinq rendus de la ville (0.11a4) sur six cadrages, au même instant.
#   xvfb-run godot --path . --rendering-driver opengl3 --resolution 1920x1080 -s res://outils/vues_rendus.gd -- /tmp/dossier [1 à 6]
extends SceneTree
const E = preload("res://moteur/moteur.gd")


func _initialize() -> void:
	_essai.call_deferred()


func _photo(nom: String) -> void:
	for i in 15:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0] + "/" + nom + ".png")


func _essai() -> void:
	DirAccess.make_dir_recursive_absolute(OS.get_cmdline_user_args()[0])
	var p = load("res://jeu/principal.tscn").instantiate()
	root.add_child(p)
	p.ville_vive = true
	var jeu = root.get_node("Jeu")
	root.get_node("Sons").guide = false
	root.get_node("Sons").saisons = true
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
	jeu.world.t = 2
	p._maj()
	jeu.change.emit()
	await create_timer(4.0).timeout
	carte.set_process(false)          # même instant pour tous : rien ne bouge d'un rendu à l'autre
	jeu.set_process(false)
	var Rendu = load("res://jeu/rendu_ville.gd")
	var ville = carte.ville
	var vues := [["1_centre", "centre", 0.85], ["2_ouvrier", "ouvrier", 0.7], ["3_industriel", "industriel", 0.5], ["4_front_de_mer", "touristique", 0.5], ["5_campagne", "", 0.4], ["6_ville", "", 0.0]]
	var seul: String = OS.get_cmdline_user_args()[1] if OS.get_cmdline_user_args().size() > 1 else ""
	for v in vues:
		if seul != "" and not v[0].begins_with(seul):
			continue
		if v[1] != "":
			carte.viser_quartier(v[1], v[2])
		elif v[2] > 0.0:
			var r: Rect2 = ville.emprise_ville()
			carte.viser(Vector2(r.position.x + r.size.x * 0.27, r.position.y + r.size.y * 0.82), v[2])
		else:
			carte.ajuster()
		for k in Rendu.PROFILS:
			carte.rendu.regler(k, 1.0)
			ville.regler_detail(carte.zoom)
			carte._points.queue_redraw()
			await _photo(v[0] + "_" + k)
			print("RENDU ", v[0], " ", k, " appels ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), " video ", int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0), " Mo ; image ", snappedf(carte.rendu.memoire(), 0.1), " Mo")
	carte.viser_quartier("centre", 0.6)
	p.contempler(false)
	for k in ["original", "miniature"]:
		carte.rendu.regler(k, 1.0)
		await _photo("7_jeu_" + k)
	quit()
