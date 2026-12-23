# Audit de la 0.11a5 : ce qui bouge encore en pause, captures des écrans à regarder, appels de dessin par zoom et par rendu.
#   xvfb-run godot --path . --rendering-driver opengl3 --resolution 1920x1080 -s res://outils/audit_011a5.gd -- /tmp/dossier pause|vues|banc
extends SceneTree
const E = preload("res://moteur/moteur.gd")
const S = preload("res://jeu/style.gd")


func _initialize() -> void:
	_essai.call_deferred()


func _photo(nom: String) -> void:
	for i in 15:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0] + "/" + nom + ".png")


func _essai() -> void:
	DirAccess.make_dir_recursive_absolute(OS.get_cmdline_user_args()[0])
	if OS.get_cmdline_user_args().size() > 2 and OS.get_cmdline_user_args()[2].is_valid_float():
		S.echelle_texte = float(OS.get_cmdline_user_args()[2])
	var p = load("res://jeu/principal.tscn").instantiate()
	root.add_child(p)
	var jeu = root.get_node("Jeu")
	root.get_node("Sons").guide = false
	root.get_node("Sons").saisons = true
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
	var carte = ecran.carte
	var etape: String = OS.get_cmdline_user_args()[1]
	if etape == "pause":
		# la partie comme le joueur la voit : barres affichées, temps arrêté par le bouton pause
		for cas in [[2, "ete", "centre", 0.6], [2, "ete", "touristique", 0.6], [3, "automne", "centre", 0.6], [4, "hiver", "centre", 0.6]]:
			jeu.world.t = cas[0]
			p._maj()
			jeu.change.emit()
			p.vitesse = 1
			if cas[2] != "":
				carte.viser_quartier(cas[2], cas[3])
			else:
				carte.ajuster()
			await create_timer(3.0).timeout
			for mode in [["pause", 0], ["marche", 1], ["rapide", 3]]:
				jeu.mois = 0                          # loin de la fin du trimestre : pas de bilan pendant la mesure
				p._horloge = 0.0
				p.fermer_fenetres()
				p.vitesse = mode[1]
				await create_timer(0.6).timeout
				var nom := "%s_%s_%s" % [cas[1], cas[2] if cas[2] != "" else "ville", mode[0]]
				await _photo(nom + "_a")
				await create_timer(1.0).timeout
				await _photo(nom + "_b")
				print("PAUSE ", nom, " fenêtres ", p.calque_fenetres.get_child_count(), " allure ", carte.allure, " mois ", jeu.mois, " t ", jeu.world.t)
	elif etape == "vues":
		jeu.world.t = 2
		p._maj()
		jeu.change.emit()
		p.vitesse = 1
		carte.ajuster()
		await create_timer(5.0).timeout
		p.vitesse = 0
		if OS.get_cmdline_user_args().size() < 3:
			await _photo("a_ville_en_jeu")
			carte.viser_quartier("centre", 0.6)
			await _photo("b_centre")
			carte.viser_quartier("industriel", 0.22)
			await _photo("c_gare_de_loin")
		p._options()
		await _photo("d_options")
		p.fermer_fenetres()
		p.aller("usine")
		await create_timer(1.0).timeout
		await _photo("e_usine")
		p.fermer_fenetres()
		p.aller("ville")
		root.get_node("Sons").rendu = "crt"
		jeu.world.t = 4
		p._maj()
		jeu.change.emit()
		p.vitesse = 1
		carte.viser_quartier("centre", 0.6)
		await create_timer(5.0).timeout
		p.vitesse = 0
		await _photo("f_cathodique_neige")
		carte.ajuster()
		await _photo("g_cathodique_ville")
		root.get_node("Sons").rendu = "original"
		await _photo("h_original_neige_ville")
	elif etape == "fenetres":
		# les fenêtres tiennent-elles dans l'écran ? hauteur de chacune contre celle de l'écran
		for nom in ["_options", "vitrine", "_fin", "musee", "guide"]:
			p.fermer_fenetres()
			if not p.has_method(nom):
				continue
			p.call(nom)
			for i in 6:
				await process_frame
			for f in p.calque_fenetres.get_children():
				if f is PanelContainer:
					print("FENETRE %s échelle %.2f : %d × %d à (%d, %d), écran %d × %d, dépasse de %d en haut et %d en bas" % [nom, S.echelle_texte, f.size.x, f.size.y,
							f.position.x, f.position.y, p.size.x, p.size.y, maxi(0, -int(f.position.y)), maxi(0, int(f.position.y + f.size.y - p.size.y))])
		p.fermer_fenetres()
	elif etape == "banc":
		jeu.world.t = 6
		p._maj()
		jeu.change.emit()
		p.vitesse = 1
		await create_timer(4.0).timeout
		var vp := root.get_viewport_rid()
		RenderingServer.viewport_set_measure_render_time(vp, true)
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		Engine.max_fps = 0
		for rendu in ["original", "miniature", "crt"]:
			root.get_node("Sons").rendu = rendu
			for z in [0.0, 0.16, 0.22, 0.35, 0.6, 1.0]:
				for v in [1, 3]:
					p.vitesse = v
					if z == 0.0:
						carte.ajuster()
					else:
						carte.viser_quartier("centre", z)
					for i in 20:
						await process_frame
					print("BANC %s zoom %.3f vitesse %d : %s ; vidéo %d Mo ; %d voitures, %d passants" % [rendu, carte.zoom, v, await _mesure(vp),
							int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0), carte._circulation.autos.size(), carte._pietons.gens.size()])
	quit()


func _mesure(vp: RID) -> String:
	for i in 5:
		await process_frame
	var n := 12
	var pr := 0.0
	var cpu := 0.0
	var gpu := 0.0
	var t0 := Time.get_ticks_usec()
	for i in n:
		await process_frame
		pr += Performance.get_monitor(Performance.TIME_PROCESS)
		cpu += RenderingServer.viewport_get_measured_render_time_cpu(vp)
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(vp)
	return "image %5.1f ms | script %5.2f ms | rendu cpu %5.2f ms gpu %5.1f ms | %4d appels, %5d objets" % [(Time.get_ticks_usec() - t0) / 1000.0 / n,
			pr * 1000.0 / n, cpu / n, gpu / n, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)]
