# Captures de Bellandi en ville (règles 0.10) : ses concessions rouges, ses coupés dans les rues, et la fiche du Salon.
#   xvfb-run godot --path . --rendering-driver opengl3 --resolution 1920x1080 -s res://outils/vues_bellandi.gd -- /tmp/dossier
extends SceneTree
const E = preload("res://moteur/moteur.gd")
const IA = preload("res://moteur/ia.gd")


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
	root.get_node("Sons").saisons = false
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
	jeu.world.t = 32
	IA.nouveaux_venus(jeu.world)
	var bel = null
	for c in jeu.world.companies:
		if c.name == "Bellandi":
			bel = c
	print("Bellandi : ", bel != null, " ", bel.dealers if bel else [])
	var carte = ecran.carte
	for k in 2:
		jeu.world.offres = []
		jeu.trimestre_suivant()
		await create_timer(0.5).timeout
		p.fermer_fenetres()
	carte.rafraichir()
	p._maj()
	var lot: String = jeu.lot_de(bel, bel.dealers[0])
	carte.viser(carte.ville.centre_parcelle(carte.ville.parcelle(lot)) + Vector2(0, -60), 0.6)
	await create_timer(6.0).timeout
	root.get_texture().get_image().save_png(dossier + "/bellandi_ville.png")
	jeu.world.t = 35
	jeu.salons["1958"] = {"t": 33, "nouveaute": ""}
	p.salon()
	await create_timer(1.5).timeout
	root.get_texture().get_image().save_png(dossier + "/bellandi_salon.png")
	p.fermer_fenetres()
	# rachat : Montclair dépose le bilan au trimestre d'avant
	var O = load("res://moteur/offres.gd")
	var mo = null
	for c in jeu.world.companies:
		if c.name == "Montclair":
			mo = c
	mo.bankrupt = true
	mo.faillite_t = jeu.world.t - 1
	jeu.world.offres = []
	O._rachats(jeu.world)
	print("offres : ", jeu.world.offres.size())
	if not jeu.world.offres.is_empty():
		p._fenetre_offre(jeu.world.offres[0])
		await create_timer(1.5).timeout
		root.get_texture().get_image().save_png(dossier + "/rachat.png")
	print("captures faites")
	quit()
