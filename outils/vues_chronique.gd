# Captures des décors de la chronique (0.9a6) : une vue par événement visible.
#   xvfb-run … godot --path . --rendering-driver opengl3 --resolution 1920x1080 --script res://outils/vues_chronique.gd -- DOSSIER [noms]
extends SceneTree
const D = preload("res://moteur/D.gd")
const Ville = preload("res://ville/ville.gd")
const E = preload("res://moteur/moteur.gd")


func _initialize() -> void:
	_essai.call_deferred()


func _essai() -> void:
	var args := OS.get_cmdline_user_args()
	var dossier: String = args[0] if args.size() > 0 else "/tmp/vues_chronique"
	var voulues: Array = Array(args[1].split(",")) if args.size() > 1 else []
	DirAccess.make_dir_recursive_absolute(dossier)
	var p = load("res://jeu/principal.tscn").instantiate()
	root.add_child(p)
	p.ville_vive = true
	var jeu = root.get_node("Jeu")
	root.get_node("Sons").guide = false
	for i in 30:
		await process_frame
	p.fermer_fenetres()
	p._fondation_usine()
	jeu.nouvelle_partie("Minerva", 7)
	p._fondation_quartiers()
	var ecran = p.ecrans["ville"]
	ecran.choisir_terrain(E.free_lots(jeu.world, "residentiel")[0])
	ecran.choisir_terrain(E.free_lots(jeu.world, "bourgeois")[0])
	jeu.commande({"cmd": "found", "capacity": 200, "dealers": ecran.choisis.duplicate(), "lots": ecran.lots_choisis.duplicate()})
	ecran.mode_fondation = false
	jeu.commande({"cmd": "design_model", "name": "Familiale", "body": "break", "engine": "4s", "finish": "eco", "price": 6040, "immediate": true})
	p.debut_partie()
	p.fermer_fenetres()
	jeu.joueur.cash += 3000000.0
	for t in 4:
		jeu.trimestre_suivant()
		for i in 3:
			await process_frame
		p.fermer_fenetres()
		jeu.world.offres = jeu.world.offres.filter(func(x): return x["company"] != jeu.joueur.name)
	var v = p.ecrans["ville"]
	var carte = v.carte
	var ville = carte.ville
	var pr: float = Ville.axe_u(ville.ligne_cote)
	var milieu: float = ville.digues[ville.digues.size() / 2].get_center().y
	var usine: Dictionary = {}
	for a in ville.parcelles:
		if a.get("usage", "") == "usine_joueur":
			usine = a
	var centre: Vector2 = Ville.plan(ville.centre_quartier("centre"))
	var vues := [
		["pavoise_centre", D.qidx(1950, 3), centre, 0.5, 6.0],
		["pavoise_mer", D.qidx(1950, 3), Vector2(pr, milieu), 0.5, 2.0],
		["meeting", D.qidx(1952, 3), centre, 0.3, 0.0],
		["greve", D.qidx(1953, 3), Vector2(Ville.fin_u(usine["i"], usine["l"]) - 0.4, Ville.fin_v(usine["j"], usine["h"])), 0.6, 6.0],
		["grand_froid", D.qidx(1954, 1), Vector2(pr, milieu), 0.4, 10.0],
		["grand_froid_ville", D.qidx(1954, 1), centre, 0.4, 1.0],
		["hiver_ordinaire", D.qidx(1955, 1), centre, 0.4, 10.0],
		["plage_bondee", D.qidx(1956, 3), Vector2(pr + 0.5, milieu), 0.6, 9.0],
		["rationnement", D.qidx(1957, 2), centre, 0.3, 25.0],
		["printemps_ordinaire", D.qidx(1958, 2), centre, 0.3, 25.0],
		["course", D.qidx(1960, 3), Vector2(pr - 0.2, milieu), 0.55, 6.0],
		["course_large", D.qidx(1960, 3), Vector2(pr - 0.2, milieu), 0.3, 1.0],
	]
	for vue in vues:
		if not voulues.is_empty() and not voulues.has(vue[0]):
			continue
		jeu.world.t = vue[1]
		carte.viser(Ville.ecran(vue[2].x, vue[2].y), vue[3])
		if vue[0] == "meeting":                    # on attend la patrouille au-dessus de la ville
			for k in 400:
				await create_timer(0.1).timeout
				if not carte._large._vol.is_empty():
					break
			var vol: Dictionary = carte._large._vol          # on amène la patrouille au-dessus de la vue (elle vole à 1,5 de haut)
			vol["p"] = vue[2] + Vector2(1.43, 1.43) - vol["d"] * 0.8
			vol["fin"] = 6.0
			await create_timer(0.7).timeout
		elif vue[0] == "course":
			await create_timer(vue[4]).timeout
			for k in 240:
				await create_timer(0.25).timeout
				var pl = carte._chronique.peloton
				if pl != null and pl.attente <= 0.0 and absf(pl.tete - 0.9 - milieu) < 0.25:
					break
		else:
			await create_timer(vue[4]).timeout
		root.get_texture().get_image().save_png("%s/%s.png" % [dossier, vue[0]])
		print("vue ", vue[0], " : décors ", carte.decors, ", saison ", carte.saison)
	quit()
