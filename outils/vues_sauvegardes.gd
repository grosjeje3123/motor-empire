# Captures du gestionnaire de sauvegardes (0.10).

extends SceneTree
const E = preload("res://moteur/moteur.gd")
const Ville = preload("res://ville/ville.gd")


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
	jeu.commande({"cmd": "design_model", "name": "Familiale", "body": "break", "engine": "4s", "finish": "eco", "price": 6040, "immediate": true, "ligne": "a"})
	p.debut_partie()
	p.fermer_fenetres()
	p.vitesse = 0
	jeu.joueur.cash += 3000000.0
	for t in 5:
		jeu.trimestre_suivant()
		await process_frame
		p.fermer_fenetres()
		jeu.world.offres = jeu.world.offres.filter(func(x): return x["company"] != jeu.joueur.name)
	await create_timer(1.0).timeout
	p._prendre_vignette()
	jeu.sauver_emplacement(1)
	for k in 2:
		p._prendre_vignette()
		jeu.trimestre_suivant()
		await process_frame
		p.fermer_fenetres()
		await create_timer(0.5).timeout
	p._sauvegardes()
	await create_timer(1.5).timeout
	root.get_texture().get_image().save_png(dossier + "/sauvegardes.png")
	p.fermer_fenetres()
	p.contempler(true)
	await create_timer(2.0).timeout
	root.get_texture().get_image().save_png(dossier + "/contempler.png")
	print("captures faites")
	quit()
