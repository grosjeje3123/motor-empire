# Captures des deux lignes de carrosserie du joueur (0.10a2) : bureau d'études (Moderne et Élégance), rues, une du journal.
#   xvfb-run godot --path . --rendering-driver opengl3 --resolution 1920x1080 -s res://outils/vues_lignes.gd -- /tmp/dossier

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
	jeu.teinte = "rouge"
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
	jeu.joueur.cash += 6000000.0
	for x in [["Mignonne", "citadine", "b"], ["Riviera", "coupe", "b"], ["Ambassade", "berline", "b"], ["Trafic", "utilitaire", "a"]]:
		print(jeu.commande({"cmd": "design_model", "name": x[0], "body": x[1], "engine": "4s", "finish": "eco", "price": 6500, "ligne": x[2]})["message"])
	for t in 10:
		jeu.trimestre_suivant()
		await process_frame
		p.fermer_fenetres()
		jeu.world.offres = jeu.world.offres.filter(func(x): return x["company"] != jeu.joueur.name)
	p.aller("conception")
	await create_timer(0.6).timeout
	var conc = p.ecrans["conception"]
	conc.body = "berline"
	conc.ligne = "a"
	conc.rafraichir()
	await create_timer(1.2).timeout
	root.get_texture().get_image().save_png(dossier + "/conception_moderne.png")
	conc.ligne = "b"
	conc.rafraichir()
	await create_timer(1.2).timeout
	root.get_texture().get_image().save_png(dossier + "/conception_elegance.png")
	conc.body = "utilitaire"
	conc.rafraichir()
	await create_timer(1.2).timeout
	root.get_texture().get_image().save_png(dossier + "/conception_utilitaire.png")
	p.fermer_fenetres()
	p.aller("ville")
	var carte = p.ecrans["ville"].carte
	for i in 900:
		carte._process(0.1)
	var parc := 0
	for a in carte._circulation.autos:
		if a["sp"].has_meta("marque") and a["sp"].get_meta("marque") == jeu.couleur(jeu.joueur):
			parc += 1
	print("voitures du joueur dans les rues : ", parc)
	carte.viser_quartier("centre", 1.6)
	await create_timer(2.5).timeout
	root.get_texture().get_image().save_png(dossier + "/rues_centre.png")
	carte.viser_quartier("residentiel", 1.6)
	await create_timer(2.5).timeout
	root.get_texture().get_image().save_png(dossier + "/rues_residentiel.png")
	p.journal()
	await create_timer(1.5).timeout
	root.get_texture().get_image().save_png(dossier + "/journal.png")
	print("captures faites")
	quit()
