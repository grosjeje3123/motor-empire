# 0.10a21 : « Quel terrain remplacer ? », le bureau d'études de la première voiture, le bilan des premières
# ventes (temps en pause, « Reprendre »), l'usine après trois agrandissements.
#   xvfb-run godot --path . --rendering-driver opengl3 --resolution 1920x1080 -s res://outils/vues_10a21.gd -- /tmp/dossier
extends SceneTree
const E = preload("res://moteur/moteur.gd")


func _initialize() -> void:
	_essai.call_deferred()


func _photo(nom: String, dossier: String) -> void:
	for i in 6:
		await process_frame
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
	ecran.choisir_terrain(E.free_lots(jeu.world, "residentiel")[0])
	ecran.choisir_terrain(E.free_lots(jeu.world, "ouvrier")[0])
	ecran.choisir_terrain(E.free_lots(jeu.world, "centre")[0])
	await _photo("1_remplacer", dossier)
	ecran._remplacement.queue_free()
	ecran.choisir_terrain(E.free_lots(jeu.world, "centre")[0], "ouvrier")
	jeu.commande({"cmd": "found", "capacity": 200, "dealers": ecran.choisis.duplicate(), "lots": ecran.lots_choisis.duplicate()})
	ecran.mode_fondation = false
	p._fondation_voiture()
	var conc = p.ecrans["conception"]
	conc.body = "citadine"
	conc.rafraichir()
	await _photo("2_premiere_voiture", dossier)
	conc._lancer()
	for i in 10:
		await process_frame
	p.fermer_fenetres()
	jeu.world.offres = jeu.world.offres.filter(func(x): return x["company"] != jeu.joueur.name)
	p.vitesse = 3
	p._en_continu = true
	jeu.trimestre_suivant()
	p._en_continu = false
	p._maj()
	await _photo("3_premier_bilan", dossier)
	p.fermer_fenetres()
	jeu.joueur.cash = 9000000.0
	for d in [100, 300, 200]:
		jeu.commande({"cmd": "change_capacity", "delta": d}, false)
		jeu.world.offres = jeu.world.offres.filter(func(x): return x["company"] != jeu.joueur.name)
		jeu.trimestre_suivant()
		p.fermer_fenetres()
	p.vitesse = 0
	p.pause_de_reglage = false
	p.aller("production")
	p.ecrans["production"].section = "agrandir"
	p.ecrans["production"].rafraichir()
	p._maj()
	for i in 4:
		await process_frame
	for sc in p.ecrans["production"].find_children("*", "ScrollContainer", true, false):
		sc.scroll_vertical = 100000
	await _photo("4_usine_pleine", dossier)
	quit(0)
