# Captures de la 0.13a1 : la même rue en 1950, 1955 et 1960 (voitures d'avant-guerre, antennes, circulation).
#   xvfb-run godot --path . --rendering-driver opengl3 --resolution 1920x1200 -s res://outils/vues_epoque.gd -- /tmp/dossier
extends SceneTree
const E = preload("res://moteur/moteur.gd")


func _initialize() -> void:
	_essai.call_deferred()


func _photo(nom: String) -> void:
	for i in 15:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0] + "/" + nom + ".png")


func _essai() -> void:
	DirAccess.make_dir_recursive_absolute(OS.get_cmdline_user_args()[0])
	var p = load("res://jeu/principal.tscn").instantiate()
	root.add_child(p)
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
	p.ville_vive = true
	var carte = ecran.carte
	p.contempler(true, true)
	for etape in [[0, "1950"], [20, "1955"], [40, "1960"]]:
		while jeu.world.t < etape[0] and not jeu.finie():
			jeu.joueur.cash = maxf(jeu.joueur.cash, 3000000.0)     # la partie doit aller au bout : on ne joue pas, on regarde
			p._avancer(1)
			for i in 3:
				await process_frame
			p.fermer_fenetres()
		p.vitesse = 0
		p.contempler(true, true)
		# le saut dans le temps a laissé en route les voitures de l'époque d'avant : on vide les rues
		for q in carte._rues:
			carte._circulation.reduire(q, 0)
		await create_timer(45.0).timeout
		for vue in [["centre", 0.62], ["ouvrier", 0.8]]:
			carte.viser_quartier(vue[0], vue[1])
			await create_timer(12.0).timeout
			await _photo("%s_%s" % [vue[0], etape[1]])
			var anc := 0
			var autos := 0
			var garees_anc := 0
			for sp in carte._garees:
				if is_instance_valid(sp) and sp.has_meta("ancienne"):
					garees_anc += 1
			for a in carte._circulation.autos:
				if a.get("partir", false) or a.get("sortir", false) or a.has("vers_sortie") or not is_instance_valid(a["sp"]):
					continue
				if a["sp"].has_meta("ancienne"):
					anc += 1
				elif a["sp"].has_meta("marque"):
					autos += 1
			print("ÉPOQUE %s %s : t=%d ; en circulation : %d d'avant-guerre, %d de marque ; garées : %d d'avant-guerre sur %d ; %d antennes sur %d toits" % [etape[1], vue[0],
					jeu.world.t, anc, autos, garees_anc, carte._garees.size(), carte._antennes.poses(), carte._antennes.toits.size()])
		p.contempler(false)
	quit()
