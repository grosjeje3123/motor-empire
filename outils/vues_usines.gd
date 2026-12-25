# 0.15a5 : les autres usines et les cours, vues sur la carte ; l'écran Usine.
#   xvfb-run godot --path . --rendering-driver opengl3 --resolution 1920x1200 -s res://outils/vues_usines.gd -- /tmp/dossier
extends SceneTree
const E = preload("res://moteur/moteur.gd")

func _initialize() -> void:
	_essai.call_deferred()

func _photo(nom: String) -> void:
	for i in 12:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0] + "/" + nom + ".png")

func _essai() -> void:
	var a := OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(a[0])
	var p = load("res://jeu/principal.tscn").instantiate()
	root.add_child(p)
	p.ville_vive = true
	var jeu = root.get_node("Jeu")
	root.get_node("Sons").guide = false
	root.get_node("Sons").saisons = false
	for i in 30:
		await process_frame
	p.fermer_fenetres()
	p._fondation_usine()
	jeu.nouvelle_partie("Minerva", 7)
	p._fondation_quartiers()
	var ecran = p.ecrans["ville"]
	for q in ["centre", "residentiel"]:
		ecran.choisir_terrain(E.free_lots(jeu.world, q)[0])
	jeu.commande({"cmd": "found", "capacity": 200, "dealers": ecran.choisis.duplicate(), "lots": ecran.lots_choisis.duplicate()})
	ecran.mode_fondation = false
	jeu.commande({"cmd": "design_model", "name": "Familiale", "body": "berline", "engine": "4s", "finish": "eco", "price": 6040, "immediate": true})
	p.debut_partie()
	p.fermer_fenetres()
	p.vitesse = 0
	jeu.world.t = 12
	jeu.joueur.cash = 20000000.0
	var j = jeu.joueur
	j.models[0].stock = 90
	j.models[0].stock_value = 300000.0
	j.sites = [{"site": "corons", "places": 150, "reste": 0, "corps": "", "part": 1.0}, {"site": "mer", "places": 450, "reste": 0, "corps": "berline", "part": 1.0},
			{"site": "terril", "places": 300, "reste": 2, "corps": "", "part": 1.0}]
	j.capacity = 800
	p.contempler(true)
	p._maj()
	jeu.change.emit()
	await create_timer(6.0).timeout
	var carte = ecran.carte
	carte.cadrer_ville() if carte.has_method("cadrer_ville") else null
	await _photo("ville")
	for cle in carte.ville.terrains_usine:
		var t: Dictionary = carte.ville.terrains_usine[cle]
		print(cle, " ", t)
		carte.viser(carte.ville.centre_parcelle(t), 0.6)
		await create_timer(1.0).timeout
		await _photo("site_" + cle)
	for t in carte.ville.parcelles:
		if t.get("usage", "") == "usine_joueur":
			carte.viser(carte.ville.centre_parcelle(t), 0.6)
			await create_timer(1.0).timeout
			await _photo("site_principal")
	p.contempler(false)
	p.aller("usine")
	for s in ["produire", "chaine", "usines"]:
		p._ecran("production").section = s
		p._ecran("production").rafraichir()
		await create_timer(1.0).timeout
		await _photo("ecran_" + s)
	print("FINI")
	quit()
