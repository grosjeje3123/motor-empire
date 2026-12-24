# Captures de la 0.12a1 : la barre à huit entrées, les quatre lectures de la carte, la fenêtre Direction.
#   xvfb-run godot --path . --rendering-driver opengl3 --resolution 1920x1200 -s res://outils/vues_012.gd -- /tmp/dossier
extends SceneTree
const E = preload("res://moteur/moteur.gd")


func _initialize() -> void:
	_essai.call_deferred()


func _photo(nom: String) -> void:
	for i in 15:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0] + "/" + nom + ".png")
	print("vue ", nom)


func _essai() -> void:
	DirAccess.make_dir_recursive_absolute(OS.get_cmdline_user_args()[0])
	var p = load("res://jeu/principal.tscn").instantiate()
	root.add_child(p)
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
	for k in 5:                              # cinq trimestres : des ventes, un classement, un palmarès
		p._avancer(1)
		for i in 4:
			await process_frame
		p.fermer_fenetres()
	p.vitesse = 0
	var carte = ecran.carte
	carte.ajuster()
	await create_timer(3.0).timeout
	for l in ["ville", "commerce", "industrie", "concurrence"]:
		p.lire_carte(l)
		await _photo("carte_" + l)
	p.lire_carte("commerce")
	carte.viser_quartier("centre", 0.3)
	await _photo("carte_commerce_centre")
	p.lire_carte("ville")
	for e in ["cap", "equipe", "concurrents", "reseau", "finances"]:
		p.aller(e)
		await _photo("fenetre_" + e)
	p.aller("ville")
	quit()
