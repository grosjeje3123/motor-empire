# Captures de la croissance de la ville (0.9a9) : chantiers et îlots neufs.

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
	var cr = carte._croissance
	for cible in [14, 23, 39]:
		while jeu.world.t < cible:
			jeu.trimestre_suivant()
			await process_frame
			p.fermer_fenetres()
			jeu.world.offres = jeu.world.offres.filter(func(x): return x["company"] != jeu.joueur.name)
		jeu.mois = 1
		await create_timer(0.5).timeout
		var vise = null
		for s in cr.sites:
			if s["etat"] == "chantier":
				vise = s
		print("t=%d chantiers=%d finis=%d" % [jeu.world.t, cr.compte("chantier"), cr.compte("fini")])
		if vise != null:
			var c: Vector2i = vise["cell"]
			carte.viser(Ville.ecran(Ville.bloc_u(c.x) + 0.5, Ville.bloc_v(c.y) + 0.5), 0.55)
			await create_timer(3.0).timeout
			root.get_texture().get_image().save_png(dossier + "/chantier_%d.png" % jeu.world.t)
	carte.viser(Ville.ecran(Ville.axe_u(13), Ville.axe_v(11)), 0.2)
	await create_timer(3.0).timeout
	root.get_texture().get_image().save_png(dossier + "/vue_1960.png")
	print("captures faites")
	quit()
