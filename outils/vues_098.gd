# Captures de la 0.9a8 : affiches et portes ouvertes en ville, fenêtre Concessions (campagnes, maire), bureau
# d'études (équipes), planche à dessin (lignes et leurs effets), tracteurs.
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
	p.fermer_fenetres()
	jeu.commande({"cmd": "campaign_start", "type": "affiches", "duree": 4})
	jeu.commande({"cmd": "campaign_start", "type": "portes_ouvertes", "duree": 1, "cible": "centre"})
	var lib: Array = E.free_lots(jeu.world, "centre")
	if not lib.is_empty():
		jeu.commande({"cmd": "dealer_open", "district": "centre", "lot": lib[0]})
	jeu.commande({"cmd": "lab_hire"})
	var carte = p.ecrans["ville"].carte
	await create_timer(1.0).timeout
	var c: Vector2 = Ville.plan(carte.ville.centre_quartier("centre"))
	carte.viser(Ville.ecran(c.x, c.y), 0.5)
	await create_timer(5.0).timeout
	root.get_texture().get_image().save_png(dossier + "/ville_campagnes.png")
	p.aller("reseau")
	await create_timer(1.0).timeout
	root.get_texture().get_image().save_png(dossier + "/concessions.png")
	p.aller("recherche")
	await create_timer(1.0).timeout
	root.get_texture().get_image().save_png(dossier + "/recherche.png")
	p.aller("conception")
	await create_timer(1.0).timeout
	root.get_texture().get_image().save_png(dossier + "/conception.png")
	print("captures faites")
	quit()
