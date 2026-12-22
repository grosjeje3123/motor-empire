# Vues de contrôle de la 0.9a5 : les feuillages au printemps, en été et en automne, et la plage en été.
#   godot --path . --rendering-driver opengl3 --resolution 1920x1080 --script res://outils/vues_decor.gd -- DOSSIER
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
	var ss = v.carte._sol_saison
	var pl = v.carte._plage
	print("arbres ", ss.arbres, " serviettes ", pl.serviettes, " parasols ", pl.parasols, " nageurs ", pl.nageurs)
	for etape in ["printemps", "ete", "automne"]:
		jeu.trimestre_suivant()
		for i in 3:
			await process_frame
		p.fermer_fenetres()
		jeu.world.offres = jeu.world.offres.filter(func(x): return x["company"] != jeu.joueur.name)
		p.aller("ville")
		v.selection = ""
		v.rafraichir()
		v.carte.viser_quartier("bourgeois", 0.5)
		await create_timer(9.0).timeout
		for i in 3:
			await process_frame
		root.get_texture().get_image().save_png(dossier + "/arbres_%s.png" % etape)
		if etape == "ete" and pl.serviettes > 0:
			var o = pl.sable.objets[pl.sable.objets.size() / 2]["p"]
			v.carte.viser(preload("res://ville/ville.gd").ecran(o.x + 0.15, o.y), 1.0)
			await create_timer(1.0).timeout
			root.get_texture().get_image().save_png(dossier + "/plage.png")
	quit()
