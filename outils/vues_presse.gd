# 0.18a2 : les photos de presse prises dans une ville sans mer (celles de la côte : vues_017.gd photos).
#   xvfb-run … -s res://outils/vues_presse.gd -- <dossier> <ville>, puis outils/presse/ville.py <dossier> <paysage>
extends "res://outils/vues_018.gd"


func _go() -> void:
	var a := OS.get_cmdline_user_args()
	dossier = a[0]
	if a.size() > 2 and a[2] != "":
		vues = Array(a[2].split(","))
	p = load("res://jeu/principal.tscn").instantiate()
	root.add_child(p)
	p.ville_vive = true
	var jeu = root.get_node("Jeu")
	root.get_node("Sons").guide = false
	for i in 20:
		await process_frame
	jeu.regler_duree(1975)
	p._fondation_usine(a[1])
	jeu.nouvelle_partie("Minerva", 7, "hasard", a[1])
	p._reconstruire_ecrans()
	p._fondation_quartiers()
	await create_timer(1.0).timeout
	var ecran = p.ecrans["ville"]
	for d in ["residentiel", "centre"]:
		if not E.free_lots(jeu.world, d).is_empty():
			ecran.choisir_terrain(E.free_lots(jeu.world, d)[0])
	jeu.commande({"cmd": "found", "capacity": 200, "dealers": ecran.choisis.duplicate(), "lots": ecran.lots_choisis.duplicate()})
	ecran.mode_fondation = false
	jeu.commande({"cmd": "design_model", "name": "Familiale", "body": "break", "engine": "4s", "finish": "eco", "price": 6040, "immediate": true})
	p.debut_partie()
	p.fermer_fenetres()
	var carte = ecran.carte
	var f = carte._chronique.fetes
	var ville = carte.ville
	p.vitesse = 0
	p.contempler(true)
	p._sortie_contemplation.visible = false
	carte.calque.visible = false
	for x in [["foraine", D.qidx(1962, 2), 0, 1.25], ["grand_hiver", D.qidx(1963, 1), 0, 1.0], ["rallye", D.qidx(1966, 1), 1, 1.4], ["flamme", D.qidx(1968, 1), 0, 1.6],
			["lune", D.qidx(1969, 3), 0, 1.1], ["jubile", D.qidx(1975, 2), 1, 1.35]]:
		if not vues.is_empty() and not vues.has("photo_" + x[0]):
			continue
		carte.tour.arreter()
		jeu.world.t = x[1]
		p.mois = x[2]
		jeu.mois = x[2]
		carte.suivre = false
		await create_timer(1.0).timeout
		p.fermer_fenetres()
		var ou: Vector2 = Ville.plan(ville.centre_quartier("centre"))
		if x[0] == "foraine":
			ou = f.lieu_foraine
		elif x[0] == "grand_hiver" and not ville.quais.is_empty():      # la rivière, à la hauteur du centre
			ou.y = ville.sol._v_riviere(ville.sol.cours(ville.carte["eau"][0]["trace"]), ou.x)
		carte.viser(Ville.ecran(ou.x, ou.y) + (Vector2(0, -110) if x[0] == "foraine" else Vector2.ZERO), x[3])
		if x[0] in ["rallye", "flamme", "jubile"]:
			for k in 300:
				await create_timer(0.1).timeout
				if carte.tour.phase == "passage" and carte.tour.tete > {"rallye": 4.6, "flamme": 3.2, "jubile": 4.4}[x[0]]:
					break
			carte.viser(carte.tour.a_suivre(), x[3])
			await create_timer(0.6).timeout
		else:
			await create_timer(9.0).timeout
		await _photo("photo_" + x[0], 0.1)
	quit()
