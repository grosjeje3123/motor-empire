# Patine (0.11a1, 0.11a3) : la ville de près et de loin, avec et sans les ombres de contact.
#   xvfb-run godot --path . --rendering-driver opengl3 --resolution 1920x1080 -s res://outils/vues_patine.gd -- /tmp/dossier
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
	var V = load("res://ville/ville.gd")
	# chaque vue deux fois : avec et sans les ombres de contact
	for vue in [["centre", 0.9], ["ouvrier", 0.9], ["bourgeois", 0.8], ["residentiel", 0.5]]:
		carte.viser_quartier(vue[0], vue[1])
		carte.ville.ombres.visible = true
		await _photo(vue[0])
		carte.ville.ombres.visible = false
		await _photo(vue[0] + "_sans")
	carte.ville.ombres.visible = true
	carte.ajuster()
	await _photo("loin")
	quit()
