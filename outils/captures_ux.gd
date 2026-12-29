# Captures d'écran d'un parcours de joueur, au format de la tablette, pour un audit d'ergonomie.
#   xvfb-run -s "-screen 0 2304x1440x24" godot --path . --resolution 2304x1440 -s res://outils/captures_ux.gd -- DOSSIER [grand]
extends SceneTree

const D = preload("res://moteur/D.gd")
const E = preload("res://moteur/moteur.gd")

var p
var jeu
var dossier := ""


func _initialize() -> void:
	_visite.call_deferred()


func _attendre(n: int = 5) -> void:
	for i in n:
		await process_frame


func _photo(nom: String) -> void:
	await _attendre(14)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(dossier + "/" + nom + ".png")
	print("photo ", nom)


func _ecran(nom: String, photo: String) -> void:
	p.fermer_fenetres()
	p.aller(nom)
	await _photo(photo)


func _visite() -> void:
	dossier = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(dossier)
	D.charger()
	jeu = root.get_node("Jeu")
	root.get_node("Sons").guide = false
	if OS.get_cmdline_user_args().size() > 1 and OS.get_cmdline_user_args()[1] == "grand":       # le réglage « Grand texte »
		root.get_node("Sons").grand_texte = true
		load("res://jeu/style.gd").echelle_texte = 1.15
	p = load("res://jeu/principal.tscn").instantiate()
	root.add_child(p)
	await _attendre(40)
	await _photo("01_accueil")
	p.fermer_fenetres()
	jeu.regler_duree(1975)
	p._fondation_usine()
	await _photo("02_fonder_sa_marque")
	p._fondation_quartiers()
	var ville = p.ecrans["ville"]
	for q in ["residentiel", "ouvrier"]:
		ville.choisir_terrain(E.free_lots(jeu.world, q)[0])
	await _photo("03_choisir_ses_quartiers")
	jeu.commande({"cmd": "found", "capacity": 200, "dealers": ville.choisis.duplicate(), "lots": ville.lots_choisis.duplicate()})
	ville.mode_fondation = false
	ville.carte.surlignes = []
	p._fondation_voiture()
	var conc = p.ecrans["conception"]
	await _photo("04_projets")
	conc.dessiner()
	conc.body = "berline"
	conc.engine = "4s"
	conc.finish = "eco"
	conc.nom = "Aronde"
	conc.prix = 5600
	conc.rafraichir()
	await _photo("04b_premiere_voiture")
	conc._lancer()
	await _attendre()
	p.fermer_fenetres()
	jeu.commande({"cmd": "set_rd_budget", "amount": 80000}, false)
	jeu.commande({"cmd": "set_ad_budget", "amount": 15000}, false)
	jeu.commande({"cmd": "set_research", "tech": "oht"}, false)
	await _photo("05_premier_trimestre_en_ville")
	var offre := false
	var une := false
	for q in 15:
		p._suivant()
		await _attendre()
		if q == 3:
			await _photo("06_rapport_trimestriel")
		p.fermer_fenetres()
		if not offre and q > 3 and not jeu.offres().is_empty():
			offre = true
			await _photo("07_ville_avec_une_decision")
			p._fenetre_offre(jeu.offres()[0])
			await _photo("08_une_offre")
			p.fermer_fenetres()
	p.aller("ville")
	ville.selection = "residentiel"
	ville.rafraichir()
	await _photo("09_fiche_de_quartier")
	ville.selection = ""
	ville.rafraichir()
	p._concession("residentiel")
	await _photo("10_une_concession")
	await _ecran("conception", "11_etudes_dessiner")
	await _ecran("recherche", "12_etudes_recherche")
	await _ecran("production", "13_usine")
	await _ecran("reseau", "14_commerce_concessions")
	await _ecran("publicite", "15_commerce_publicite")
	await _ecran("catalogue", "16_catalogue")
	var cat = p.ecrans["catalogue"]
	cat._essayer(jeu.joueur.active_models()[0], jeu.joueur.active_models()[0].price + 500.0)
	await _photo("16b_catalogue_essai")
	cat._essayer(jeu.joueur.active_models()[0], jeu.joueur.active_models()[0].price)
	p.aller("conception")
	p.ecrans["conception"].rafraichir()
	for b in p.ecrans["conception"].pied.get_children():
		b.pressed.emit()
	await _photo("11b_etude_douteuse")
	await _ecran("finances", "17_finances")
	await _ecran("cap", "18_direction_cap")
	await _ecran("concurrents", "19_direction_concurrents")
	p._dossier(jeu.world.companies[1])
	await _photo("20_dossier_concurrent")
	p.fermer_fenetres()
	p.aller("ville")
	p.lire_carte("concurrence")
	await _photo("21_ville_parts_de_marche")
	p.lire_carte("ville")
	p.bureau()
	await _photo("22_bureau_du_directeur")
	for b in p.calque_fenetres.find_children("*", "Button", true, false):
		if b.has_meta("voir_objets"):
			b.button_pressed = true
	await _photo("22b_bureau_objets")
	p.fermer_fenetres()
	p._regler_vitesse(1)
	await _photo("23_temps_en_marche")
	quit()
