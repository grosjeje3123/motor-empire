# Vues de contrôle de la 0.9a5 : le centre-ville aux quatre saisons, la ville entière et un gros plan en hiver.
#   godot --path . --rendering-driver opengl3 --resolution 1920x1080 --script res://outils/vues_saisons.gd -- DOSSIER
extends SceneTree

const E = preload("res://moteur/moteur.gd")
const O = preload("res://moteur/offres.gd")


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
	jeu.joueur.cash += 3000000.0
	var v = p.ecrans["ville"]
	for vue in [["hiver", "centre", 0.5], ["hiver_pres", "bourgeois", 0.85], ["hiver_large", "centre", 0.16], ["printemps", "centre", 0.5], ["ete", "centre", 0.5], ["automne", "centre", 0.5], ["automne_pres", "bourgeois", 0.85]]:
		if vue[0] in ["printemps", "ete", "automne"]:
			jeu.trimestre_suivant()
			for i in 3:
				await process_frame
			p.fermer_fenetres()
			jeu.world.offres = jeu.world.offres.filter(func(x): return x["company"] != jeu.joueur.name)
		p.aller("ville")
		v.selection = ""
		v.rafraichir()
		v.carte.viser_quartier(vue[1], vue[2])
		await create_timer(9.0).timeout          # le fondu de la saison et de la météo prend une seconde et demie
		for i in 3:
			await process_frame
		root.get_texture().get_image().save_png(dossier + "/" + vue[0] + ".png")
		print(vue[0], " : ", v.carte.saison, " ", jeu.world.date())
	quit()
