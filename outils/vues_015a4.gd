# Captures de la 0.15a4 : une partie menée jusqu'en 1975 par le moteur (les concurrents renouvellent leur gamme, le
# joueur sort une voiture tous les deux ans), et la ville en 1957, 1966 et 1974.
#   xvfb-run godot --path . --rendering-driver opengl3 --resolution 1920x1200 -s res://outils/vues_015a4.gd -- /tmp/dossier
extends SceneTree
const E = preload("res://moteur/moteur.gd")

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
	root.get_node("Sons").guide = false
	root.get_node("Sons").saisons = false
	for i in 30:
		await process_frame
	p.fermer_fenetres()
	p._fondation_usine()
	jeu.fin_voulue = jeu.FIN_COMPLET
	jeu.nouvelle_partie("Minerva", 7)
	p._fondation_quartiers()
	var ecran = p.ecrans["ville"]
	for q in ["centre", "residentiel"]:
		var libres: Array = E.free_lots(jeu.world, q)
		if not libres.is_empty():
			ecran.choisir_terrain(libres[0])
	jeu.commande({"cmd": "found", "capacity": 300, "dealers": ecran.choisis.duplicate(), "lots": ecran.lots_choisis.duplicate()})
	ecran.mode_fondation = false
	jeu.commande({"cmd": "design_model", "name": "Familiale", "body": "berline", "engine": "4s", "finish": "eco", "price": 6040, "immediate": true})
	p.debut_partie()
	p.fermer_fenetres()
	p.vitesse = 0
	var corps := ["citadine", "break", "utilitaire", "coupe", "berline"]
	var k := 0
	while jeu.world.t < 97:
		jeu.joueur.cash = maxf(jeu.joueur.cash, 6000000.0)
		if jeu.world.t % 8 == 2:
			jeu.commande({"cmd": "design_model", "name": "%s %d" % [corps[k % 5].capitalize(), 1950 + jeu.world.t / 4], "body": corps[k % 5],
					"engine": "4s", "finish": "std", "price": 7600, "ligne": "b" if k % 2 else "a"}, false)
			k += 1
		jeu.trimestre_suivant()
		await process_frame
		p.fermer_fenetres()
		if jeu.world.t > 56 and jeu.world.t % 4 == 0 or jeu.world.t in [90, 91, 93, 94, 95]:
			await create_timer(5.0).timeout          # la rue se renouvelle
		if jeu.world.t in (a[1].split(",") as Array).map(func(x): return int(x)) if a.size() > 1 else jeu.world.t in [30, 66, 96]:
			p.contempler(true)
			p._maj()
			jeu.change.emit()
			var carte = ecran.carte
			await create_timer(9.0).timeout
			var vus := {}
			for q in jeu.parc:
				for v in carte._flotte(q):
					vus[String(v[0]).get_file().get_basename()] = true
			print("T ", jeu.world.t, " silhouettes ", vus.keys())
			var an: int = 1950 + jeu.world.t / 4
			for q in ["centre", "ouvrier", "residentiel", "bourgeois"]:
				carte.viser_quartier(q, 1.1)
				await create_timer(4.0).timeout
				await _photo("ville_%d_%s" % [an, q])
			p.contempler(false)
	print("FINI")
	quit()
