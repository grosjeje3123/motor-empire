# Captures de la réunion de crise et de la page de faillite (0.10a4).
#   xvfb-run godot --path . --rendering-driver opengl3 --resolution 1920x1080 -s res://outils/vues_crise.gd -- /tmp/dossier
extends SceneTree
const E = preload("res://moteur/moteur.gd")


func _initialize() -> void:
	_essai.call_deferred()


func _photo(nom: String, dossier: String) -> void:
	await create_timer(1.4).timeout
	root.get_texture().get_image().save_png(dossier + "/" + nom + ".png")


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
	var c = jeu.joueur
	for t in 9:
		jeu.trimestre_suivant()
		await process_frame
		p.fermer_fenetres()
		jeu.world.offres = jeu.world.offres.filter(func(x): return x["company"] != c.name)
	c.cash = 260000.0
	c.debt = c.credit_line() + 420000.0
	c.over_limit = 2
	c.rd_budget = 80000.0
	c.ad_budget = 40000.0
	c.last["util"] = 0.55
	p._maj()
	p._crise()
	await _photo("reunion_de_crise", dossier)
	p.fermer_fenetres()
	c.cash = 0.0
	c.debt = c.credit_line() * 3.0
	c.over_limit = 3
	jeu.trimestre_suivant()
	await process_frame
	p.fermer_fenetres()
	p._fin()
	await _photo("faillite", dossier)
	print("captures faites")
	quit()
