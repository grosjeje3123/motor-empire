# Les champs aux quatre saisons, de loin (sol cuit) et de près (labour, moisson).
#   xvfb-run godot --path . --rendering-driver opengl3 --resolution 1920x1080 -s res://outils/vues_champs.gd -- /tmp/dossier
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
	for q in [[0, "hiver"], [1, "printemps"], [2, "ete"], [3, "automne"]]:
		jeu.world.t = q[0]
		p._maj()
		jeu.change.emit()
		await create_timer(8.0).timeout
		print(q[1], " ", carte._tracteurs.travail)
		carte.ajuster()
		await _photo(q[1] + "_loin")
		var ou: Vector2 = carte._tracteurs.engins[0].position
		if q[0] == 0:
			ou = load("res://ville/ville.gd").ecran(carte._tracteurs.champs[0]["centre"].x, carte._tracteurs.champs[0]["centre"].y)
		carte.viser(ou, 0.55)
		await _photo(q[1] + "_pres")
	quit()
