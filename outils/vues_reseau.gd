# Vues de contrôle de la 0.9a2 : fenêtre des concessions, fenêtre « Gérer la concession ».
#   godot --path . --rendering-driver opengl3 --resolution 1920x1080 --script res://outils/vues_reseau.gd -- DOSSIER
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
	ville.choisir_terrain(E.free_lots(jeu.world, "bourgeois")[0])
	jeu.commande({"cmd": "found", "capacity": 200, "dealers": ville.choisis.duplicate(), "lots": ville.lots_choisis.duplicate()})
	ville.mode_fondation = false
	jeu.commande({"cmd": "design_model", "name": "Familiale", "body": "break", "engine": "4s", "finish": "eco", "price": 6040, "immediate": true})
	p.debut_partie()
	p.fermer_fenetres()
	jeu.joueur.cash += 4000000.0
	for etude in [{"cmd": "design_model", "name": "Puce", "body": "citadine", "engine": "bi", "finish": "eco", "price": 3900},
			{"cmd": "design_model", "name": "Grand Large", "body": "berline", "engine": "4m", "finish": "luxe", "price": 11500}]:
		jeu.commande(etude)
		for t in 5:
			jeu.trimestre_suivant()
			for i in 3:
				await process_frame
			p.fermer_fenetres()
	p.aller("reseau")
	for i in 12:
		await process_frame
	root.get_texture().get_image().save_png(dossier + "/concessions.png")
	p.fermer_fenetres()
	p.aller("ville")
	p._concession("bourgeois")
	for i in 12:
		await process_frame
	root.get_texture().get_image().save_png(dossier + "/gerer.png")
	quit()
