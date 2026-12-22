# Le train (à quai, vu de l'avant ; au départ, vu de l'arrière) et les tracteurs (labour, moisson), de près.
#   xvfb-run godot --path . --rendering-driver opengl3 --resolution 1920x1080 -s res://outils/vues_vehicules.gd -- /tmp/dossier
extends SceneTree
const E = preload("res://moteur/moteur.gd")
const Ville = preload("res://ville/ville.gd")


func _initialize() -> void:
	_essai.call_deferred()


func _photo(nom: String, dossier: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(dossier + "/" + nom + ".png")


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
	var carte = ecran.carte
	var tr = carte._train
	# à quai, arrivé (vu de l'avant)
	tr._sortant = false
	tr.etat = "a_quai"
	tr.tete = 0.08
	tr._minuteur = 999.0
	for i in 5:
		await process_frame
	carte.viser(tr.vehicules[1].position, 0.8)
	for i in 20:
		await process_frame
	await _photo("train_avant", dossier)
	carte.viser(tr.vehicules[3].position, 0.45)
	for i in 20:
		await process_frame
	await _photo("train_rame", dossier)
	# au départ, vers la campagne (vu de l'arrière)
	tr._sortant = true
	tr.etat = "depart"
	tr.vitesse = 0.0
	tr.tete = 0.08 + tr.longueur_rame() + 1.5
	for i in 3:
		await process_frame
	tr.etat = "a_quai"
	carte.viser(tr.vehicules[1].position, 0.8)
	for i in 20:
		await process_frame
	await _photo("train_arriere", dossier)
	# tracteurs : printemps (labour), été (moisson)
	root.get_node("Sons").saisons = true
	for q in [[1, "labour"], [2, "moisson"]]:
		jeu.world.t = q[0]
		for i in 90:
			await process_frame
		var tc = carte._tracteurs
		var vus := 0
		for e in tc.engins:
			if e.visible:
				carte.viser(e.position, 1.0)
				for i in 10:
					await process_frame
				await _photo("tracteur_%s_%d" % [q[1], vus], dossier)
				vus += 1
				if vus >= 2:
					break
	print("ok")
	quit()
