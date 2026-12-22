# Captures du circuit d'essai (0.10a12) : vue d'ensemble, de près, la ville autour.
#   xvfb-run godot --path . --rendering-driver opengl3 --resolution 1920x1080 -s res://outils/vues_circuit.gd -- /tmp/dossier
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
	jeu.commande({"cmd": "design_model", "name": "Sport", "body": "coupe", "engine": "6s", "finish": "luxe", "price": 9800, "immediate": true})
	jeu.commande({"cmd": "design_model", "name": "Ville", "body": "citadine", "engine": "4s", "finish": "eco", "price": 4200})
	p.debut_partie()
	p.fermer_fenetres()
	p.vitesse = 0
	var carte = ecran.carte
	var ville = carte.ville
	var Ville = load("res://ville/ville.gd")
	if ville.circuit.is_empty():
		print("pas de circuit")
		quit()
		return
	var a: Dictionary = ville.circuit["parcelle"]
	print("circuit sur ", a["id"], " ", a["i"], ",", a["j"], " ", a["l"], "x", a["h"], " selon_v=", ville.circuit["selon_v"], " poses=", ville.circuit["poses"].size())
	var r: Rect2 = ville.circuit["rect"]
	var c: Vector2 = Ville.ecran(r.get_center().x, r.get_center().y)
	var vues := [["ensemble", c + Vector2(0, -40), 0.22], ["pres", c + Vector2(0, -60), 0.45],
			["tribunes", Ville.ecran(ville.circuit["poses"][1][1].x, ville.circuit["poses"][1][1].y) + Vector2(0, -60), 0.9],
			["portail", Ville.ecran(ville.circuit["porte"].x, ville.circuit["porte"].y) + Vector2(0, -60), 0.9],
			["ville", c + Vector2(400, -200), 0.1]]
	for v in vues:
		carte.viser(v[1], v[2])
		for f in 40:
			await process_frame
		await create_timer(1.5).timeout
		root.get_texture().get_image().save_png(dossier + "/%s.png" % v[0])
	# imprévus : une panne sur la grande ligne droite, un tête-à-queue
	if carte._essais.size() >= 2:
		var ea: Dictionary = carte._essais[0]
		var eb: Dictionary = carte._essais[1]
		carte.provoquer_incident(ea, "panne")
		var t0 := Time.get_ticks_msec()
		while ea["etat"] != "arret" and Time.get_ticks_msec() - t0 < 8000:
			await process_frame
		ea["minuteur"] = 30.0
		await create_timer(1.8).timeout
		carte.viser(ea["sp"].position + Vector2(0, -20), 1.0)
		await create_timer(1.2).timeout
		root.get_texture().get_image().save_png(dossier + "/panne.png")
		carte.provoquer_incident(eb, "tete")
		carte.viser(eb["sp"].position + Vector2(0, -20), 0.8)
		await create_timer(0.7).timeout
		root.get_texture().get_image().save_png(dossier + "/tete_a_queue.png")
	# coups bas : un concurrent espionne les essais, l'usine d'un autre a été sabotée
	var w = jeu.world
	var riv = jeu.entreprise_usine("usine_rival")
	riv.espions[jeu.joueur.name] = w.t + 4
	var riv2 = jeu.entreprise_usine("usine_rival_2")
	riv2.sabotage_t = w.t
	await create_timer(1.5).timeout
	if carte._coups.espion != null:
		carte.viser(carte._coups.espion.position + Vector2(0, -30), 1.0)
		await create_timer(4.0).timeout
		root.get_texture().get_image().save_png(dossier + "/espion.png")
	if not carte._coups._feux.is_empty():
		var sp: Sprite2D = carte._coups._feux[0]["sp"]
		carte.viser(sp.position + Vector2(0, -120), 0.45)
		await create_timer(1.5).timeout
		root.get_texture().get_image().save_png(dossier + "/sabotage.png")
	print("captures faites")
	quit()
