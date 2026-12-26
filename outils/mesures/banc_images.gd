# 0.16a1 : les images les plus lentes, pas la moyenne. La ville roule, la vue glisse ; temps de script de chaque image
# (médiane, 95 %, 99 %, pire) et appels de dessin, à cinq zooms. Sur le poste de travail : à comparer avant / après.
#   xvfb-run godot --path . --rendering-driver opengl3 --resolution 1920x1080 -s res://outils/mesures/banc_images.gd -- [images]
extends SceneTree


func _initialize() -> void:
	_essai.call_deferred()


func _essai() -> void:
	var N := int(OS.get_cmdline_user_args()[0]) if not OS.get_cmdline_user_args().is_empty() else 240
	var E = load("res://moteur/moteur.gd")
	var p = load("res://jeu/principal.tscn").instantiate()
	root.add_child(p)
	p.ville_vive = true
	var jeu = root.get_node("Jeu")
	root.get_node("Sons").guide = false
	for i in 30:
		await process_frame
	jeu.nouvelle_partie("Minerva", 7)
	jeu.commande({"cmd": "found", "capacity": 200, "dealers": ["residentiel", "centre"], "lots": {"residentiel": E.free_lots(jeu.world, "residentiel")[0], "centre": E.free_lots(jeu.world, "centre")[0]}})
	jeu.commande({"cmd": "design_model", "name": "Une", "body": "berline", "engine": "4s", "finish": "std", "price": 6900, "immediate": true})
	p.fermer_fenetres()
	p.etape = "jeu"
	jeu.world.t = 22
	p._maj()
	p.aller("ville")
	var carte = p._ecran("ville").carte
	carte.allure = 1.0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	await create_timer(6.0).timeout
	print("voitures en ville : ", carte._circulation.autos.size())
	for z in [0.115, 0.16, 0.24, 0.4, 0.7]:
		carte.viser(carte.ville.centre_quartier("centre"), z)
		for i in 40:
			await process_frame
		var t: Array[float] = []
		var d := 0
		for i in N:
			carte.allure = 1.0
			if i >= N / 2:               # la seconde moitié en déplaçant la vue
				carte.monde.position += Vector2(7 if (i / 20) % 2 == 0 else -7, 3 if (i / 30) % 2 == 0 else -3)
			var t0 := Time.get_ticks_usec()
			carte._process(1.0 / 60.0)
			t.append((Time.get_ticks_usec() - t0) / 1000.0)
			await process_frame
			d = maxi(d, int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
		t.sort()
		print("zoom %.3f  carte : médiane %.2f ms, 95 %% %.2f, 99 %% %.2f, pire %.2f ; appels de dessin %d ; textures %d Mo" % [carte.zoom, t[N / 2], t[int(N * 0.95)], t[int(N * 0.99)], t[-1], d, int(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0)])
	# le coût d'un déplacement : images entières, étiquettes redessinées à chaque image ou non
	for z in [0.115, 0.3]:
		carte.viser(carte.ville.centre_quartier("centre"), z)
		for mode in ["immobile", "étiquettes à chaque image", "glisser()"]:
			if mode == "glisser()" and not carte.has_method("glisser"):
				continue
			for i in 20:
				await process_frame
			var t0 := Time.get_ticks_usec()
			for i in 120:
				var d := Vector2(5 if (i / 20) % 2 == 0 else -5, 0)
				if mode == "glisser()":
					carte.glisser(d)
				elif mode != "immobile":
					carte.monde.position += d
					carte.calque.queue_redraw()
				await process_frame
			print("zoom %.3f  %-26s %.1f ms par image" % [carte.zoom, mode, (Time.get_ticks_usec() - t0) / 120000.0])
	quit()
