# Banc du dézoom (0.11a4) : temps de script, appels de dessin et objets à six niveaux de zoom, avec et sans chaque calque.
#   xvfb-run godot --path . --rendering-driver opengl3 --resolution 1920x1080 -s res://outils/banc_zoom.gd -- /tmp/dossier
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
	p.ville_vive = true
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
	p.vitesse = 0
	p.contempler(true)
	var carte = ecran.carte
	jeu.world.t = 2
	p._maj()
	jeu.change.emit()
	await create_timer(4.0).timeout
	var vp := root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var ville = carte.ville
	for z in [0.11, 0.16, 0.22, 0.35, 0.6, 1.0]:
		carte.viser_quartier("centre", z)
		if z < 0.12:
			carte.ajuster()
		for i in 20:
			await process_frame
		print("ZOOM %.3f  %s" % [carte.zoom, await _mesure(vp)])
		if OS.get_cmdline_user_args().size() > 1 and z in [0.11, 0.22, 0.6]:
			for g in [["objets", ville.objets], ["ombres", ville.ombres], ["sol", ville.sol], ["sol_cuit", ville.sol_cuit], ["calque", carte.calque]]:
				var avant: bool = g[1].visible
				g[1].visible = false
				if g[0] == "sol" or g[0] == "sol_cuit":
					g[1].modulate.a = 0.0
				print("   sans %-9s %s" % [g[0], await _mesure(vp)])
				g[1].modulate.a = 1.0
				g[1].visible = avant
			var genres := {}
			for n in ville.objets.get_children():
				if n is CanvasItem and n.visible:
					var c := "decor" if n.has_meta("decor") else ("%s %s" % [n.get_class(), n.get_script().resource_path.get_file() if n.get_script() else ""])
					genres[c] = genres.get(c, 0) + 1
			print("   objets visibles : ", genres)
			carte.set_process(false)
			print("   carte figée     %s" % await _mesure(vp))
			carte.set_process(true)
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
