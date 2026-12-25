# 0.15a4 : l'échelle des véhicules et le mélange des époques, sans jouer vingt-cinq ans : un parc roulant fabriqué.
#   xvfb-run godot --path . --rendering-driver opengl3 --resolution 1920x1200 -s res://outils/vues_echelle.gd -- /tmp/dossier [trimestre]
extends SceneTree
const E = preload("res://moteur/moteur.gd")
const T = preload("res://moteur/types.gd")

func _initialize() -> void:
	_essai.call_deferred()

func _photo(nom: String) -> void:
	for i in 12:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0] + "/" + nom + ".png")

func _essai() -> void:
	var a := OS.get_cmdline_user_args()
	var t: int = int(a[1]) if a.size() > 1 else 96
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
		ecran.choisir_terrain(E.free_lots(jeu.world, q)[0])
	jeu.commande({"cmd": "found", "capacity": 300, "dealers": ecran.choisis.duplicate(), "lots": ecran.lots_choisis.duplicate()})
	ecran.mode_fondation = false
	jeu.commande({"cmd": "design_model", "name": "Familiale", "body": "berline", "engine": "4s", "finish": "eco", "price": 6040, "immediate": true})
	p.debut_partie()
	p.fermer_fenetres()
	p.vitesse = 0
	jeu.world.t = t
	jeu.parc = {}
	var parc := {}
	for ci in 3:
		var c = jeu.world.companies[ci]
		for corps in ["citadine", "berline", "break", "coupe", "utilitaire"]:
			for ne in [8, 60, 90]:
				if ne > t:
					continue
				var m = T.Model.new("%s %d" % [corps, ne], E.make_spec(corps, "4s", "std", [], [], "b" if ne == 60 else "a"), 7000.0, ne)
				c.models.append(m)
				m.retired = true
				parc["%d|%d" % [ci, c.models.size() - 1]] = {8: 4.0, 60: 40.0, 90: 90.0}[ne] if t > 70 else 40.0
	for q in jeu.world.market.keys() if not jeu.world.market.is_empty() else ["centre", "residentiel", "ouvrier", "bourgeois", "industriel", "touristique"]:
		jeu.parc[q] = parc.duplicate()
	p.contempler(true)
	p._maj()
	jeu.change.emit()
	await create_timer(25.0).timeout
	print("CIRCULATION ", ecran.carte.compte_circulation())
	for q in ["centre", "ouvrier", "residentiel", "bourgeois", "industriel"]:
		ecran.carte.viser_quartier(q, 0.8)
		await create_timer(2.0).timeout
		await _photo("%s_%d" % [q, t])
	print("FINI")
	quit()
