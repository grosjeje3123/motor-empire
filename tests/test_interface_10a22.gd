# 0.10a22 (sous xvfb-run) : bureau d'études en deux zones. Lancement et prix toujours visibles, lignes de choix d'au
# moins 60 unités, défilement gardé après un choix, glisser sur une ligne défile sans choisir, prix tapé pris en compte.
#   -- <dossier> : enregistre aussi des captures (première voiture, puis modèle suivant). Code de sortie : échecs.
extends SceneTree

const E = preload("res://moteur/moteur.gd")

var echecs := 0
var conc


func _initialize() -> void:
	_essai.call_deferred()


func _verifier(cond: bool, quoi: String) -> void:
	print(("  ok      " if cond else "  ÉCHEC   ") + quoi)
	if not cond:
		echecs += 1


func _attendre(n: int = 5) -> void:
	for i in n:
		await process_frame


func _photo(nom: String) -> void:
	if OS.get_cmdline_user_args().is_empty():
		return
	await _attendre(12)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0] + "/" + nom + ".png")


func _rangs() -> Array:
	return conc.choix.get_children().filter(func(n): return n is Button)


## Un doigt : pose, glisse de dy, lève (événements d'écran tactile, comme sur la tablette).
func _doigt(pos: Vector2, dy: float) -> void:
	var t := InputEventScreenTouch.new()
	t.position = pos
	t.pressed = true
	Input.parse_input_event(t)
	await _attendre(2)
	var pas := 12
	for i in (pas if dy != 0.0 else 0):
		var g := InputEventScreenDrag.new()
		g.relative = Vector2(0, dy / pas)
		g.position = pos + Vector2(0, dy * (i + 1) / pas)
		g.velocity = Vector2(0, dy)
		Input.parse_input_event(g)
		await _attendre(1)
	var f := InputEventScreenTouch.new()
	f.position = pos + Vector2(0, dy)
	f.pressed = false
	Input.parse_input_event(f)
	await _attendre(6)


func _visible_en_entier(n: Control) -> bool:
	return conc.get_global_rect().grow(1).encloses(n.get_global_rect())


func _essai() -> void:
	Input.emulate_touch_from_mouse = true      # se déclare tactile : sans cela, ScrollContainer ignore le doigt sur PC
	var p = load("res://jeu/principal.tscn").instantiate()
	root.add_child(p)
	p.ville_vive = true
	var jeu = root.get_node("Jeu")
	root.get_node("Sons").guide = false
	await _attendre(30)
	p.fermer_fenetres()
	p._fondation_usine()
	jeu.nouvelle_partie("Minerva", 7)
	p._fondation_quartiers()
	var ville = p.ecrans["ville"]
	ville.choisir_terrain(E.free_lots(jeu.world, "touristique")[0])
	ville.choisir_terrain(E.free_lots(jeu.world, "ouvrier")[0])
	jeu.commande({"cmd": "found", "capacity": 200, "dealers": ville.choisis.duplicate(), "lots": ville.lots_choisis.duplicate()})
	ville.mode_fondation = false
	p._fondation_voiture()
	conc = p.ecrans["conception"]
	conc.dessiner()                                 # 0.16a5 : les projets d'abord ; on passe au dessin
	await _attendre(12)

	print("Zone fixe")
	_verifier(_visible_en_entier(conc.pied), "le bouton de lancement est visible sans défiler")
	_verifier(_visible_en_entier(conc.champ_prix), "le prix aussi")
	_verifier(conc.voiture.size.y >= 150, "la voiture garde %d unités de haut" % int(conc.voiture.size.y))
	await _photo("1_premiere")

	print("Lignes à toucher")
	_verifier(_rangs().all(func(b): return b.size.y >= 60), "%d lignes d'au moins 60 unités" % _rangs().size())
	conc.body = "berline"
	conc.rafraichir()
	await _attendre()
	conc.aller_a("moteur")
	await create_timer(0.4).timeout
	var y: int = conc.defile.scroll_vertical
	_verifier(y > 50, "le raccourci « Moteur » y mène (%d)" % y)
	await _photo("2_moteurs")
	var avant: String = conc.engine
	var libres: Array = _rangs().filter(func(b): return not b.disabled and not b.button_pressed)
	await _doigt(libres[0].get_global_rect().get_center(), -160)
	_verifier(conc.engine == avant and conc.defile.scroll_vertical > y, "glisser sur une ligne défile sans choisir (%d → %d)" % [y, conc.defile.scroll_vertical])
	await create_timer(1.0).timeout            # fin de l'élan
	conc.aller_a("moteur")
	await create_timer(0.4).timeout
	y = conc.defile.scroll_vertical
	libres = _rangs().filter(func(b): return not b.disabled and not b.button_pressed)
	await _doigt(libres[0].get_global_rect().get_center(), 0)
	_verifier(conc.engine != avant, "toucher une ligne choisit (%s → %s)" % [avant, conc.engine])
	_verifier(absi(conc.defile.scroll_vertical - y) <= 2, "la position est gardée (%d → %d)" % [y, conc.defile.scroll_vertical])

	print("Prix tapé")
	conc.champ_prix.text = "5 150"
	conc.champ_prix.text_changed.emit("5 150")
	_verifier(conc.prix == 5150.0, "le prix tapé compte tout de suite, sans valider")
	await create_timer(0.7).timeout
	_verifier(conc.champ_prix.text == "5 150" and _visible_en_entier(conc.pied), "prévisions refaites, saisie intacte")
	conc._lancer()
	await _attendre()
	p.fermer_fenetres()
	_verifier(jeu.joueur.models.size() == 1 and jeu.joueur.models[0].price == 5150.0, "la voiture sort à ce prix")

	print("Modèle suivant")
	p.vitesse = 0
	for t in 6:
		jeu.world.offres = jeu.world.offres.filter(func(x): return x["company"] != jeu.joueur.name)
		jeu.trimestre_suivant()
		await _attendre(2)
		p.fermer_fenetres()
	jeu.joueur.cash += 3000000.0
	for tech in ["suspension", "freins", "injection", "securite"]:
		for x in load("res://moteur/D.gd").TECHS:
			if x.key.begins_with(tech.left(5)) and not jeu.joueur.techs.has(x.key):
				jeu.joueur.techs.append(x.key)
	jeu.joueur.contrats.append({"id": 9001, "qui": "directrice", "client": "les taxis de la ville", "body": "berline", "qte": 120, "livre": 90,
			"prix": 5500.0, "fin_t": jeu.world.t + 8, "modele": "Berline", "marge": 0.0})
	p.aller("conception")
	conc.body = "berline"          # le cas le plus chargé : remplacement, flotte en cours, usine trop petite
	jeu.joueur.capacity = 20
	conc.rafraichir()
	await _attendre(12)
	_verifier(_visible_en_entier(conc.pied) and conc.voiture.size.y >= 105, "avec toutes les alertes, le lancement reste visible (voiture : %d)" % int(conc.voiture.size.y))
	await _photo("3_suivant")
	conc.aller_a("fiche")
	await create_timer(0.4).timeout
	await _photo("4_fiche")
	print("Champs")
	p.aller("ville")
	var carte = ville.carte
	carte._tracteurs.regler("ete")
	var tc = carte._tracteurs
	var dedans := true
	for c in tc.chantiers:
		for m in c.get("passes", []):
			dedans = dedans and Geometry2D.is_point_in_polygon((m[0] + m[1]) / 2.0, tc.champs[c["champ"]]["poly"])
	_verifier(dedans, "les tracteurs travaillent dans leur champ")
	carte._sol_saison.regler("printemps", carte)
	_verifier(carte.ville.sol.material.get_shader_parameter("cultures") == Vector3i(1, 1, 0), "au printemps : blé vert et labours")
	_verifier(carte.ville.masque_champs != null and carte.ville.sol_cuit.material.get_shader_parameter("masque") != null, "de loin, le masque des cultures est posé")
	print("TOUT BON" if echecs == 0 else "%d ÉCHEC(S)" % echecs)
	quit(echecs)
