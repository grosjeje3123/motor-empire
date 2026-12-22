# Vues de contrôle de la 0.9a4 : une leçon du guide (1952), la carte du rallye, la carte du Salon.
#   godot --path . --rendering-driver opengl3 --resolution 1920x1080 --script res://outils/vues_094.gd -- DOSSIER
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
	root.get_node("Sons").guide = true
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
	jeu.joueur.cash += 2000000.0
	for t in 8:
		jeu.trimestre_suivant()
		for i in 3:
			await process_frame
		p.fermer_fenetres()
		jeu.world.offres = jeu.world.offres.filter(func(x): return x["company"] != jeu.joueur.name)
	p._guide_maj()
	for i in 12:
		await process_frame
	root.get_texture().get_image().save_png(dossier + "/lecon.png")
	var w = jeu.world
	for o in [{"type": "rallye", "qui": "ingenieur", "modele": "Familiale", "body": "break", "rival": "Adler", "epreuve": "Rallye des Cols", "cout": 47000.0, "p_abandon": 0.12, "p_victoire": 0.31},
			{"type": "salon", "qui": "directrice", "cout": 62000.0, "notoriete": 0.04, "nouveaute": ""}]:
		w.offres = w.offres.filter(func(x): return x["company"] != jeu.joueur.name)
		w.offre_seq += 1
		o["id"] = w.offre_seq
		o["company"] = jeu.joueur.name
		o["t"] = w.t
		o["expire"] = w.t + 1
		w.offres.append(o)
		p._fenetre_offre(o)
		for i in 12:
			await process_frame
		root.get_texture().get_image().save_png(dossier + "/" + o["type"] + ".png")
		p.fermer_fenetres()
	quit()
