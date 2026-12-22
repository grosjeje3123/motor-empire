# Captures du piquet de grève et des porte-voitures (0.10a10).
#   xvfb-run godot --path . --rendering-driver opengl3 --resolution 1920x1080 -s res://outils/vues_greve.gd -- /tmp/dossier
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
	jeu.teinte = "rouge"
	for t in 3:
		jeu.trimestre_suivant()
		await process_frame
		p.fermer_fenetres()
		jeu.world.offres = jeu.world.offres.filter(func(x): return x["company"] != jeu.joueur.name)
	jeu.joueur.greve_t = jeu.world.t
	jeu.joueur.last["util"] = 1.0
	var carte = ecran.carte
	for i in 30:
		carte._process(0.1)
	for u in carte.ville.parcelles:
		if u.get("usage", "") == "usine_joueur":
			carte.viser(carte.ville.ecran(carte.ville.fin_u(u["i"], u["l"]) - 0.5, carte.ville.fin_v(u["j"], u["h"])), 0.9)
	await create_timer(3.0).timeout
	root.get_texture().get_image().save_png(dossier + "/greve.png")
	# des porte-voitures : beaucoup, pour la photo
	var pv := 0
	for i in 2000:
		carte._process(0.1)
	for a in carte._circulation.autos:
		if a["sp"].texture.resource_path.ends_with("porte_voitures.png"):
			pv += 1
			carte.viser(a["sp"].position, 0.7)
	print("porte-voitures en ville : ", pv)
	await create_timer(1.0).timeout
	root.get_texture().get_image().save_png(dossier + "/porte_voitures.png")
	print("captures faites")
	quit()
