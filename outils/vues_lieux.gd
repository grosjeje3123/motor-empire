# Captures des bâtiments des interlocuteurs et du bureau du président (0.10a3).
#   xvfb-run godot --path . --rendering-driver opengl3 --resolution 1920x1080 -s res://outils/vues_lieux.gd -- /tmp/dossier

extends SceneTree
const E = preload("res://moteur/moteur.gd")


func _initialize() -> void:
	_essai.call_deferred()


func _photo(nom: String, dossier: String) -> void:
	await create_timer(1.6).timeout
	root.get_texture().get_image().save_png(dossier + "/" + nom + ".png")


func _essai() -> void:
	var dossier: String = OS.get_cmdline_user_args()[0]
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
	ecran.choisir_terrain(E.free_lots(jeu.world, "centre")[0])
	ecran.choisir_terrain(E.free_lots(jeu.world, "residentiel")[0])
	jeu.commande({"cmd": "found", "capacity": 200, "dealers": ecran.choisis.duplicate(), "lots": ecran.lots_choisis.duplicate()})
	ecran.mode_fondation = false
	jeu.commande({"cmd": "design_model", "name": "Familiale", "body": "break", "engine": "4s", "finish": "eco", "price": 6040, "immediate": true, "ligne": "a"})
	p.debut_partie()
	p.fermer_fenetres()
	p.vitesse = 0
	jeu.joueur.cash += 3000000.0
	for t in 6:
		jeu.trimestre_suivant()
		await process_frame
		p.fermer_fenetres()
		jeu.world.offres = jeu.world.offres.filter(func(x): return x["company"] != jeu.joueur.name)
	jeu.commande({"cmd": "design_model", "name": "Mignonne", "body": "citadine", "engine": "4s", "finish": "eco", "price": 4500, "ligne": "b"})
	p.aller("ville")
	var carte = ecran.carte
	var ville = carte.ville
	for id in ["avocat", "journaliste", "publicitaire", "detective", "delegue"]:
		carte.viser(ville.lieux[id].position + Vector2(0, -120), 0.55)
		await _photo("ville_" + id, dossier)
	carte.viser(ville.lieux["journaliste"].position, 0.3)
	await _photo("ville_centre", dossier)
	for id in ["publicitaire", "detective", "journaliste", "delegue", "pilote", "maire"]:
		p.interlocuteur(id)
		await _photo("fenetre_" + id, dossier)
	p.fermer_fenetres()
	p.bureau()
	await _photo("bureau", dossier)
	print("captures faites")
	quit()
