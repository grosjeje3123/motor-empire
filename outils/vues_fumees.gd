# Capture de la fumée des usines (0.10a6).
#   xvfb-run godot --path . --rendering-driver opengl3 --resolution 1920x1080 -s res://outils/vues_fumees.gd -- /tmp/dossier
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
	jeu.joueur.cash += 3000000.0
	for t in 4:
		jeu.trimestre_suivant()
		await process_frame
		p.fermer_fenetres()
		jeu.world.offres = jeu.world.offres.filter(func(x): return x["company"] != jeu.joueur.name)
	var carte = ecran.carte
	print("sources de fumée : ", carte._fumees._sources.size(), " util ", jeu.joueur.last.get("util", 0.0))
	carte._fumees._regler()
	for x in carte._fumees._sources:
		print(x["usage"], " échelle ", x["sp"].scale, " pos ", x["sp"].position, " visible ", x["sp"].visible, " force ", x["force"], " z ", carte._fumees.z_index, " vis ", carte._fumees.visible)
	for u in carte.ville.parcelles:
		if u.get("usage", "") == "usine_rival":
			carte.viser(carte.ville.centre_parcelle(u), 0.45)
	await create_timer(3.0).timeout
	root.get_texture().get_image().save_png(dossier + "/fumee_rival.png")
	for u in carte.ville.parcelles:
		if u.get("usage", "") == "usine_joueur":
			carte.viser(carte.ville.centre_parcelle(u), 0.45)
	await create_timer(3.0).timeout
	root.get_texture().get_image().save_png(dossier + "/fumee_joueur.png")
	print("captures faites")
	quit()
