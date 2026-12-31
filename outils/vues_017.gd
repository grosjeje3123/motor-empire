# 0.17a1 : captures des décors de 1961 à 1975 (jeu/fetes.gd, jeu/chronique.gd).
#   xvfb-run … godot --path . --rendering-driver opengl3 --resolution 1920x1200 -s res://outils/vues_017.gd -- DOSSIER [noms]
extends SceneTree
const D = preload("res://moteur/D.gd")
const Ville = preload("res://ville/ville.gd")
const E = preload("res://moteur/moteur.gd")


func _initialize() -> void:
	_essai.call_deferred()


func _essai() -> void:
	var args := OS.get_cmdline_user_args()
	var dossier: String = args[0]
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
	jeu.regler_duree(1975)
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
	jeu.joueur.cash += 30000000.0
	print("suite ", jeu.world.suite_active(), " chaine ", jeu.world.chaine, " fin ", jeu.world.end_t)
	var carte = p.ecrans["ville"].carte
	var ville = carte.ville
	p.contemplation = true
	var pr: float = Ville.axe_u(ville.ligne_cote)
	var milieu: float = ville.digues[ville.digues.size() / 2].get_center().y
	var centre: Vector2 = Ville.plan(ville.centre_quartier("centre"))
	print("digues ", ville.digues, " ligne ", ville.ligne_cote, " pr ", pr, " centre ", centre)
	var f = carte._chronique.fetes
	# nom : [trimestre, mois du trimestre, où, zoom, attente, suivre le cortège]
	var vues := {
		"foraine": [D.qidx(1962, 2), 0, "foraine", 0.62, 5.0],
		"foraine_large": [D.qidx(1962, 2), 0, "foraine", 0.34, 1.0],
		"foraine_pres": [D.qidx(1962, 2), 0, "foraine", 1.05, 1.0],
		"rallye": [D.qidx(1966, 1), 1, "cortege", 0.62, 16.0],
		"rallye_pres": [D.qidx(1966, 1), 1, "cortege", 1.1, 2.0],
		"flamme": [D.qidx(1968, 1), 0, "cortege", 0.85, 18.0],
		"lune": [D.qidx(1969, 3), 0, "lune", 0.42, 9.0],
		"lune_pres": [D.qidx(1969, 3), 0, "lune", 0.95, 1.5],
		"pietonne": [D.qidx(1972, 2), 0, "pietonne", 0.85, 5.0],
		"pietonne_large": [D.qidx(1972, 2), 0, "pietonne", 0.42, 1.0],
		"defile": [D.qidx(1975, 2), 1, "cortege", 0.70, 26.0],
		"defile_pres": [D.qidx(1975, 2), 1, "cortege", 1.1, 14.0],
	}
	if voulues.has("ecrans"):
		await _ecrans(p, jeu, dossier)
		quit()
		return
	if voulues.has("photos"):
		await _photos(p, jeu, carte, dossier)
		quit()
		return
	for n in vues:
		if not voulues.is_empty() and not voulues.has(n):
			continue
		var vue: Array = vues[n]
		if jeu.world.t != vue[0]:
			carte.tour.arreter()
			jeu.world.t = vue[0]
		p.vitesse = 0
		p.mois = vue[1]
		jeu.mois = vue[1]
		await create_timer(0.5).timeout
		var ou: Vector2 = centre
		match vue[2]:
			"foraine": ou = f.lieu_foraine
			"pietonne": ou = f.lieu_pietonne
		carte.suivre = vue[2] == "cortege"
		carte.viser(Ville.ecran(ou.x, ou.y) - (Vector2(0, 150) if vue[2] == "foraine" else Vector2.ZERO), vue[3])
		if vue[2] == "cortege":
			for k in 200:
				await create_timer(0.1).timeout
				if carte.tour.phase == "passage" and carte.tour.tete > 2.0:
					break
			carte.viser(carte.tour.a_suivre(), vue[3])
			carte.suivre = true
		p.fermer_fenetres()
		await create_timer(vue[4]).timeout
		p.vitesse = 0
		p.mois = vue[1]
		jeu.mois = vue[1]
		root.get_texture().get_image().save_png("%s/%s.png" % [dossier, n])
		print("vue ", n, " : décors ", carte.decors, ", mois ", jeu.mois_annee(), ", cortège ", carte.tour.genre, " ", carte.tour.phase, " ", snappedf(carte.tour.tete, 0.1), " bandeau ", p._en_ville, " ", f.compte)
	quit()


func _photo(dossier: String, n: String) -> void:
	await process_frame
	root.get_texture().get_image().save_png("%s/%s.png" % [dossier, n])
	print("vue ", n)


## Les fenêtres : unes du journal, décisions, publicité, spot.
func _ecrans(p, jeu, dossier: String) -> void:
	var Ev = load("res://jeu/evenements.gd")
	var Cf = load("res://moteur/carrefours.gd")
	p.vitesse = 0
	for t in [45, 49, 57, 61, 64, 71, 72, 78, 79, 85, 89, 94, 98, 101]:
		jeu.world.t = t
		E.update_events(jeu.world)
		Cf.actualiser(jeu.world)
		for ev in Ev.tous(jeu.world):
			if ev["t"] == t:
				p.fermer_fenetres()
				if not Cf.du_moment(jeu.world, jeu.joueur).is_empty():
					p.carrefour()
				else:
					p.evenement(ev)
				await create_timer(0.8).timeout
				await _photo(dossier, "une_%d_%s" % [t, ev["cle"]])
	p.fermer_fenetres()
	jeu.world.t = 76
	E.update_events(jeu.world)
	p.aller("publicite")
	await create_timer(1.0).timeout
	await _photo(dossier, "publicite")
	print(jeu.commande({"cmd": "campaign_start", "type": "television", "duree": 4}))
	p.spot_tele()
	for x in [["spot_1", 3.0], ["spot_2", 4.6], ["spot_3", 4.4]]:
		await create_timer(x[1]).timeout
		await _photo(dossier, x[0])
	p.fermer_fenetres()
	jeu.world.t = 98
	E.update_events(jeu.world)
	p.aller("finances")
	await create_timer(1.0).timeout
	await _photo(dossier, "finances")


## Les photos de presse prises dans la ville du jeu, sans interface (outils/presse/ville.py les tire en noir et blanc).
func _photos(p, jeu, carte, dossier: String) -> void:
	var f = carte._chronique.fetes
	var ville = carte.ville
	p.vitesse = 0
	p.contempler(true)
	p._sortie_contemplation.visible = false
	carte.calque.visible = false
	var pr: float = Ville.axe_u(ville.ligne_cote)
	for x in [["foraine", D.qidx(1962, 2), 0, 1.25], ["grand_hiver", D.qidx(1963, 1), 0, 1.15], ["rallye", D.qidx(1966, 1), 1, 1.5], ["flamme", D.qidx(1968, 1), 0, 1.7],
			["lune", D.qidx(1969, 3), 0, 1.2], ["pietonne", D.qidx(1972, 2), 0, 1.35], ["jubile", D.qidx(1975, 2), 1, 1.4]]:
		carte.tour.arreter()
		jeu.world.t = x[1]
		p.mois = x[2]
		jeu.mois = x[2]
		carte.suivre = false
		var ou: Vector2 = Ville.plan(ville.centre_quartier("centre"))
		var dec := Vector2.ZERO
		match x[0]:
			"foraine": ou = f.lieu_foraine; dec = Vector2(0, -110)
			"pietonne": ou = f.lieu_pietonne; dec = Vector2(0, 20)
			"grand_hiver": ou = Vector2(pr, ville.digues[4].get_center().y)
		await create_timer(1.0).timeout
		if x[0] == "pietonne":
			ou = f.lieu_pietonne
		if x[0] == "foraine":
			ou = f.lieu_foraine
		carte.viser(Ville.ecran(ou.x, ou.y) + dec, x[3])
		if x[0] in ["rallye", "flamme", "jubile"]:
			for k in 300:
				await create_timer(0.1).timeout
				if carte.tour.phase == "passage" and carte.tour.tete > {"rallye": 6.0, "flamme": 3.2, "jubile": 4.6}[x[0]]:
					break
			carte.viser(carte.tour.a_suivre(), x[3])
			await create_timer(0.6).timeout
		else:
			await create_timer(9.0).timeout
		await _photo(dossier, "photo_" + x[0])

