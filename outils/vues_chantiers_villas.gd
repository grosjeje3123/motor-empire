# Captures des chantiers de villas et des accessoires de voirie (0.10a11).
#   xvfb-run godot --path . --rendering-driver opengl3 --resolution 1920x1080 -s res://outils/vues_chantiers_villas.gd -- /tmp/dossier
extends SceneTree
const E = preload("res://moteur/moteur.gd")


func _initialize() -> void:
	_essai.call_deferred()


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
	jeu.commande({"cmd": "design_model", "name": "Familiale", "body": "break", "engine": "4s", "finish": "eco", "price": 6040, "immediate": true})
	p.debut_partie()
	p.fermer_fenetres()
	p.vitesse = 0
	jeu.croissance_emplois = false
	var carte = ecran.carte
	var cr = carte._croissance
	cr.avancer(0.1, 0.5)
	var Ville = load("res://ville/ville.gd")
	for fam in ["bourgeois", "touristique", "pavillons"]:
		var site = null
		for s in cr.sites:
			if s["fam"] == fam:
				site = s
				break
		if site == null:
			print("pas de site ", fam)
			continue
		var c: Vector2i = site["cell"]
		carte.viser(Ville.ecran(Ville.bloc_u(c.x) + 0.5, Ville.bloc_v(c.y) + 0.5) + Vector2(0, -60), 0.75)
		for k in 4:
			cr.tau_force = float(site["t0"]) + [0.5, 1.7, 3.2, 4.5][k]
			for f in 4:
				cr.avancer(0.1, 0.75)
				await process_frame
			await create_timer(0.8).timeout
			root.get_texture().get_image().save_png(dossier + "/%s_%d.png" % [fam, k])
	print("captures faites")
	quit()
