# Captures du train : à l'arrivée, à quai, au départ.
extends SceneTree
const E = preload("res://moteur/moteur.gd")
const Ville = preload("res://ville/ville.gd")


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
	ecran.choisir_terrain(E.free_lots(jeu.world, "residentiel")[0])
	ecran.choisir_terrain(E.free_lots(jeu.world, "bourgeois")[0])
	jeu.commande({"cmd": "found", "capacity": 200, "dealers": ecran.choisis.duplicate(), "lots": ecran.lots_choisis.duplicate()})
	ecran.mode_fondation = false
	jeu.commande({"cmd": "design_model", "name": "Familiale", "body": "break", "engine": "4s", "finish": "eco", "price": 6040, "immediate": true})
	p.debut_partie()
	p.fermer_fenetres()
	p.vitesse = 0
	var carte = p.ecrans["ville"].carte
	var tr = carte._train
	print("voie : ", tr.rail.size(), " points, ", tr.longueur)
	var faits := {}
	for k in 1200:
		await create_timer(0.1).timeout
		var e: String = tr.etat
		var cle := e + ("_sortant" if tr._sortant else "")
		if faits.has(cle) or e == "attente":
			continue
		if e == "arrivee" and tr.tete > 1.2:
			continue
		if e == "depart" and tr.tete < 1.0:
			continue
		var q: Array = tr._sur_voie(tr.tete)
		carte.viser(Ville.ecran(q[0].x, q[0].y), 0.5)
		await create_timer(0.4).timeout
		root.get_texture().get_image().save_png("%s/%s.png" % [dossier, cle])
		faits[cle] = true
		print("vue ", cle, " tête ", tr.tete)
		if faits.size() >= 4:
			break
	quit()
