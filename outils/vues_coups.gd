# Vues de contrôle de la 0.9a1 : dossier d'un concurrent, issue d'un coup.
#   godot --path . --rendering-driver opengl3 --resolution 1920x1080 --script res://outils/vues_coups.gd -- DOSSIER
extends SceneTree

const E = preload("res://moteur/moteur.gd")


func _initialize() -> void:
	_essai.call_deferred()


func _essai() -> void:
	var dossier: String = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "/tmp"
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
	var ville = p.ecrans["ville"]
	ville.choisir_terrain(E.free_lots(jeu.world, "residentiel")[0])
	ville.choisir_terrain(E.free_lots(jeu.world, "ouvrier")[0])
	jeu.commande({"cmd": "found", "capacity": 200, "dealers": ville.choisis.duplicate(), "lots": ville.lots_choisis.duplicate()})
	ville.mode_fondation = false
	jeu.commande({"cmd": "design_model", "name": "Junior", "body": "citadine", "engine": "bi", "finish": "eco", "price": 4600, "immediate": true})
	p.debut_partie()
	p.fermer_fenetres()
	jeu.joueur.cash += 1500000.0
	for t in 9:
		jeu.trimestre_suivant()
		for i in 3:
			await process_frame
		p.fermer_fenetres()
	jeu.commande({"cmd": "set_research", "tech": "chaine"})
	var rival = jeu.rivaux()[1]
	p._dossier(rival)
	for i in 12:
		await process_frame
	root.get_texture().get_image().save_png(dossier + "/dossier.png")
	p._tenter("sabotage", rival)
	for i in 12:
		await process_frame
	root.get_texture().get_image().save_png(dossier + "/issue.png")
	quit()
