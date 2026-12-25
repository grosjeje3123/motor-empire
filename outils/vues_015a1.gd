# Captures de la 0.15a1 : le jeu complet jusqu'en 1975 — les quatre commerces en 1975, les îlots bâtis après 1962
# (barres, tours, résidences, commerces nouveaux), le mobilier et les deux-roues des années 60 et 70.
#   xvfb-run godot --path . --rendering-driver opengl3 --resolution 1920x1200 -s res://outils/vues_015a1.gd -- /tmp/dossier
extends SceneTree
const E = preload("res://moteur/moteur.gd")
const Ville = preload("res://ville/ville.gd")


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
	var sons = root.get_node("Sons")
	sons.guide = false
	sons.saisons = false
	for i in 30:
		await process_frame
	p.fermer_fenetres()
	p._fondation_usine()
	jeu.fin_voulue = jeu.FIN_COMPLET
	jeu.nouvelle_partie("Minerva", 7)
	p._fondation_quartiers()
	var ecran = p.ecrans["ville"]
	ecran.choisir_terrain(E.free_lots(jeu.world, "centre")[0])
	ecran.choisir_terrain(E.free_lots(jeu.world, "residentiel")[0])
	jeu.commande({"cmd": "found", "capacity": 200, "dealers": ecran.choisis.duplicate(), "lots": ecran.lots_choisis.duplicate()})
	ecran.mode_fondation = false
	jeu.commande({"cmd": "design_model", "name": "Familiale", "body": "break", "engine": "4s", "finish": "eco", "price": 6040, "immediate": true})
	jeu.croissance_emplois = false         # les chantiers suivent le calendrier prévu, pas l'emploi : on saute d'une année à l'autre
	p.debut_partie()
	p.fermer_fenetres()
	p.vitesse = 0
	p.contempler(true)
	var carte = ecran.carte
	var ville = carte.ville
	print("FIN ", jeu.annee_fin(), " end_t ", jeu.world.end_t)
	for t in [[40, "1960"], [72, "1968"], [103, "1975"]]:
		jeu.world.t = t[0]
		jeu.mois = 0
		p._maj()
		jeu.change.emit()
		await create_timer(6.0).timeout
		print("ANNEE ", t[1], " mobilier ", carte._mobilier.compte, " modernes ", carte._mobilier.compte_modernes(), " crosses ", carte._mobilier.compte_crosses(), "/", carte._mobilier.reverberes.size(),
				" commerces modernisés ", carte._vieillir.modernises, " refaits ", carte._vieillir.refaits, "/", carte._vieillir.commerces.size(), " circulation ", carte.compte_circulation())
		var presents := {}
		for d in carte._mobilier.dates:
			if d[0].visible:
				var nm: String = d[0].texture.resource_path.get_file().get_basename()
				presents[nm] = presents.get(nm, 0) + 1
		print("PRESENTS ", t[1], " ", presents)
		if t[1] != "1960":
			for c in ville.equip_cases:
				if ville.equip_cases[c] in ["cafe", "boulangerie", "epicerie", "atelier"]:
					carte.viser(Ville.ecran(Ville.bloc_u(c.x) + 0.8, Ville.bloc_v(c.y) + 0.9), 1.0)
					await _photo("commerce_%s_%s" % [ville.equip_cases[c], t[1]])
		carte.viser_quartier("centre", 0.9)
		await create_timer(6.0).timeout
		await _photo("rue_centre_%s" % t[1])
		if t[1] == "1975":
			await create_timer(25.0).timeout
			var vus := {}
			for au in carte._circulation.autos:
				var sp: Sprite2D = au["sp"]
				if is_instance_valid(sp) and sp.has_meta("deux_roues") and sp.modulate.a > 0.9 and not vus.has(sp.get_meta("deux_roues")) and vus.size() < 5:
					vus[sp.get_meta("deux_roues")] = true
					carte.viser(sp.position, 1.6)
					await _photo("deux_roues_%s_%s" % [t[1], sp.get_meta("deux_roues")])
			var tous := {}
			for au in carte._circulation.autos:
				if is_instance_valid(au["sp"]) and au["sp"].has_meta("deux_roues"):
					tous[au["sp"].get_meta("deux_roues")] = tous.get(au["sp"].get_meta("deux_roues"), 0) + 1
			print("DEUX ", t[1], " ", tous, " ", carte.compte_circulation())
	var n := 0
	var finis := 0
	for s in carte._croissance.sites:
		if s["etat"] == "fini":
			finis += 1
		print("SITE ", s["cell"], " ", s["fam"], " t0 ", s["t0"], " ", s["etat"], " équipement ", ville.equip_cases.get(s["cell"], ""))
		if s["etat"] == "fini" and String(s["fam"]) in ["centre", "ouvrier"] and int(s["t0"]) >= 48 and n < 6:
			n += 1
			var c: Vector2i = s["cell"]
			carte.viser(Ville.ecran(Ville.bloc_u(c.x) + 0.5, Ville.bloc_v(c.y) + 0.5), 0.7)
			await _photo("ilot_%d_%s_%d" % [n, s["fam"], 1950 + int(s["t0"]) / 4])
	print("SITES ", carte._croissance.sites.size(), " finis ", finis)
	carte.ajuster()
	await _photo("ville_1975")
	for d in carte.ville.decors:
		if carte.ville.decors[d] == "place":
			carte.viser(Ville.ecran(Ville.bloc_u(d.x) + 0.5, Ville.bloc_v(d.y) + 0.5), 1.0)
			await _photo("place_1975")
			break
	quit()
