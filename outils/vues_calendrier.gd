# Captures du calendrier : 14 Juillet, Noël, carnaval, braderie, muguet.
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
	var cal = carte._calendrier
	var ville = carte.ville
	var place: Vector2 = cal._place()
	var pr: float = Ville.axe_u(ville.ligne_cote)
	var milieu: float = ville.digues[ville.digues.size() / 2].get_center().y
	var c: Vector2 = Ville.plan(ville.centre_quartier("centre"))
	# [nom, trimestre, mois dans le trimestre, cible, zoom, attente]
	for vue in [["quatorze", 6, 0, c, 0.32, 0.0], ["noel", 7, 2, place + Vector2(-0.3, 0.3), 0.6, 5.0], ["carnaval", 4, 1, Vector2(pr, milieu), 0.55, 6.0],
			["braderie", 6, 2, c, 0.5, 5.0], ["muguet", 5, 1, c, 0.55, 5.0]]:
		jeu.world.t = vue[1]
		p.mois = vue[2]
		p._maj()
		carte.viser(Ville.ecran(vue[3].x, vue[3].y), vue[4])
		if vue[0] == "quatorze":
			for k in 300:
				await create_timer(0.1).timeout
				if cal.defile != null and cal.defile._attente <= 0.0 and cal.defile._pos > 0.45:
					break
			carte.viser(cal.defile._avion(0) + Vector2(0, 200), vue[4])
			await create_timer(0.3).timeout
		elif vue[0] == "carnaval":
			await create_timer(2.0).timeout
			var b = cal.bande
			carte.viser(Ville.ecran(b.u, b.tete - b.sens * 0.6), vue[4])
			await create_timer(1.0).timeout
		else:
			await create_timer(vue[5]).timeout
		root.get_texture().get_image().save_png("%s/%s.png" % [dossier, vue[0]])
		print("vue ", vue[0], " : ", cal.actif, " ", cal.compte.get(vue[0], -1))
	quit()
