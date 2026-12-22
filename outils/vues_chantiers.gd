# Captures des chantiers de concession et d.agrandissement d.usine (0.9a9).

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
	var carte = p.ecrans["ville"].carte
	var lib: Array = E.free_lots(jeu.world, "centre")
	print(jeu.commande({"cmd": "dealer_open", "district": "centre", "lot": lib[0]}))
	print(jeu.commande({"cmd": "change_capacity", "delta": 150}))
	p._maj()
	jeu.mois = 1
	await create_timer(1.0).timeout
	print("concessions en chantier : ", carte._chantiers.concessions.keys(), " usines : ", carte._chantiers.usines.keys())
	var a: Dictionary = carte.ville.parcelle(lib[0])
	carte.viser(Ville.ecran(Ville.bloc_u(a["i"]) + 0.5, Ville.bloc_v(a["j"]) + 0.5), 0.6)
	await create_timer(3.0).timeout
	root.get_texture().get_image().save_png(dossier + "/concession_chantier.png")
	for u in carte.ville.parcelles:
		if u.get("usage", "") == "usine_joueur":
			carte.viser(Ville.ecran(Ville.bloc_u(u["i"]) + 1.0, Ville.bloc_v(u["j"]) + 1.0), 0.45)
	await create_timer(3.0).timeout
	root.get_texture().get_image().save_png(dossier + "/usine_chantier.png")
	jeu.trimestre_suivant()
	p.fermer_fenetres()
	jeu.mois = 0
	await create_timer(2.0).timeout
	print("après : concessions ", carte._chantiers.concessions.keys(), " usines ", carte._chantiers.usines.keys())
	root.get_texture().get_image().save_png(dossier + "/usine_finie.png")
	print("captures faites")
	quit()
