# 0.15a1 (sous xvfb-run, 1920 × 1200) : le jeu complet jusqu'en 1975 — le choix de la durée à la fondation, une partie
# jouée par le joueur automatique jusqu'à la fin de 1975 dans l'interface, et la ville des années 60 et 70 (mobilier,
# mâts à crosse, commerces de 1975, immeubles, deux-roues) d'après les six planches de GPT.
extends SceneTree

const E = preload("res://moteur/moteur.gd")
const C = preload("res://moteur/commandes.gd")
const D = preload("res://moteur/D.gd")
const S = preload("res://jeu/style.gd")
const X = preload("res://jeu/explication.gd")

var echecs := 0
var p
var jeu


func _initialize() -> void:
	_essai.call_deferred()


func _verifier(cond: bool, quoi: String) -> void:
	print(("  ok      " if cond else "  ÉCHEC   ") + quoi)
	if not cond:
		echecs += 1


func _attendre(n: int = 5) -> void:
	for i in n:
		await process_frame


func _photo(nom: String) -> void:
	if OS.get_cmdline_user_args().is_empty():
		return
	await _attendre(12)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0] + "/" + nom + ".png")


func _textes(n: Node, out: Array = []) -> String:
	if n is CanvasItem and not n.visible:
		return ""
	if n is Label:
		out.append(n.text)
	elif n is RichTextLabel:
		out.append(n.get_parsed_text())
	elif n is Button:
		out.append(n.text)
	for ch in n.get_children():
		_textes(ch, out)
	return " ".join(out)


func _avec_meta(n: Node, cle: String, out: Array = []) -> Array:
	if n.has_meta(cle):
		out.append(n)
	for ch in n.get_children():
		_avec_meta(ch, cle, out)
	return out


func _essai() -> void:
	D.charger()
	p = load("res://jeu/principal.tscn").instantiate()
	root.add_child(p)
	p.ville_vive = true
	jeu = root.get_node("Jeu")
	root.get_node("Sons").guide = false
	root.get_node("Sons").saisons = false
	await _attendre(30)
	p.fermer_fenetres()

	print("Le choix de la durée, à la fondation")
	_verifier(jeu.fin_voulue == 1960 and jeu.FIN == 1960 and jeu.FIN_COMPLET == 1975, "par défaut, la démonstration : 1950 – 1960")
	p._fondation_usine()
	await _attendre(8)
	var boutons: Array = _avec_meta(p.calque_fenetres, "duree")
	_verifier(boutons.size() == 3 and boutons[0].button_pressed and not boutons[1].button_pressed and boutons[0].size.y >= 57.0,
			"trois boutons (démonstration, jeu complet, défi), « %s » choisi" % (boutons[0].text if boutons.size() == 3 else "?"))
	_verifier(jeu.world.end_t == 44 and jeu.annee_fin() == 1960 and p.stats["sous"].text == "1950 – 1960", "la partie fondée s'arrête fin 1960 (44 trimestres)")
	await _photo("1_fondation_duree")
	if boutons.size() == 3:
		boutons[1].button_pressed = true
		boutons[1].pressed.emit()
	await _attendre(4)
	_verifier(jeu.world.end_t == 104 and jeu.annee_fin() == 1975 and p.stats["sous"].text == "1950 – 1975" and "Vingt-six années" in _textes(p.calque_fenetres),
			"« %s » : 104 trimestres, l'en-tête suit, et la fenêtre dit que c'est en chantier" % (boutons[1].text if boutons.size() == 3 else "?"))
	jeu.regler_duree(1960)
	_verifier(jeu.world.end_t == 44, "on peut revenir à la démonstration avant de commencer")
	jeu.regler_duree(1975)

	print("Une partie complète : le joueur automatique, jusqu'à la fin de 1975")
	jeu.nouvelle_partie("Minerva", 7)
	_verifier(jeu.world.end_t == 104, "une nouvelle partie garde la durée choisie")
	p._reconstruire_ecrans()
	p._fondation_quartiers()
	var ville = p.ecrans["ville"]
	for q in ["residentiel", "bourgeois"]:
		ville.choisir_terrain(E.free_lots(jeu.world, q)[0])
	jeu.commande({"cmd": "found", "capacity": 200, "dealers": ville.choisis.duplicate(), "lots": ville.lots_choisis.duplicate()}, false)
	ville.mode_fondation = false
	p._fondation_voiture()
	await _attendre(10)
	var pr0: Dictionary = p.ecrans["conception"].projets[0]
	jeu.commande({"cmd": "resize_foundation", "capacity": int(pr0["plan"]["cap"])}, false)
	var ligne: Dictionary = pr0["ligne"]
	jeu.commande({"cmd": "design_model", "name": "Première", "body": ligne["body"], "engine": ligne["engine"], "finish": ligne["finish"],
			"options": ligne["options"], "price": ligne["price"], "immediate": true}, false)
	p.fermer_fenetres()
	p.etape = "jeu"
	p.aller("ville")
	await _attendre(10)
	var carte = ville.carte
	# la suite se joue toute seule : le moteur décide pour le joueur comme pour un concurrent
	jeu.joueur.is_ai = true
	jeu.world.set_meta("joueur_auto", true)
	jeu.rapports_importants = true
	var vus := {}
	var t_fin := -1
	var faillite := false
	for t in 104:
		if jeu.finie():
			break
		jeu.trimestre_suivant()
		await _attendre(1)
		p.fermer_fenetres()
		if jeu.joueur.bankrupt:
			faillite = true
		if jeu.world.t in [48, 72, 100]:
			await _attendre(20)
			vus[jeu.world.t] = [carte._mobilier.compte_crosses(), carte._vieillir.modernises, carte._vieillir.refaits, carte.ville.equip_cases.values().duplicate(),
					carte._croissance.sites.filter(func(s): return s["etat"] == "fini").size()]
			print("        %s : mâts à crosse %d, commerces en 1960 ou 1975 %d, en 1975 %d, îlots bâtis %d" % [jeu.dernier_rapport["date"], vus[jeu.world.t][0], vus[jeu.world.t][1], vus[jeu.world.t][2], vus[jeu.world.t][4]])
	t_fin = jeu.world.t
	jeu.joueur.is_ai = false
	_verifier(t_fin == 104 or faillite, "la partie va au bout : trimestre %d sur 104%s" % [t_fin, " (faillite du joueur automatique)" if faillite else ""])
	_verifier(jeu.finie() and (faillite or jeu.world.year() >= 1975 or jeu.world.t >= jeu.world.end_t), "elle est finie")
	_verifier(jeu.causes.size() >= 10 and jeu.etat_bilan.has("t"), "le bilan expliqué a suivi toute la partie (%d causes gardées)" % jeu.causes.size())
	if vus.has(48) and vus.has(100):
		_verifier(vus[48][0] == 0 and vus[100][0] > 50, "les grands mâts à crosse arrivent après 1964 : %d en 1962, %d en 1975" % [vus[48][0], vus[100][0]])
		_verifier(vus[48][2] == 0 and vus[100][2] == vus[100][1] and vus[100][2] >= 1, "les commerces refont leur devanture pour 1975 : %d sur %d" % [vus[100][2], vus[100][1]])
		_verifier(vus[100][4] > vus[48][4], "la ville continue de se bâtir après 1962 : %d îlots, puis %d" % [vus[48][4], vus[100][4]])
		var neufs_70: Array = vus[100][3].filter(func(e): return e in ["supermarche", "college", "agence_bancaire", "station_70", "pharmacie", "mjc"])
		_verifier(neufs_70.size() >= 2, "des commerces et services des années 60 et 70 ont été bâtis : %s" % str(neufs_70))
	# 0.15a2 : la valeur boursière et les actionnaires
	p.aller("finances")
	await _attendre(10)
	p.ecrans["finances"].rafraichir()
	await _attendre(6)
	var tfi := _textes(p.ecrans["finances"])
	var versements := 0.0
	for c in jeu.world.companies:
		versements += c.dividendes
	_verifier(jeu.joueur.cote and "Valeur boursière" in tfi and "Actif net" in tfi and _avec_meta(p.ecrans["finances"], "survaleur").size() == 1 and not "Valeur de l'entreprise" in tfi.replace("Valeur de l'entreprise ", ""),
			"Finances : actif net, survaleur et valeur boursière")
	_verifier(versements > 1000000.0, "les actionnaires ont reçu leur part au fil de la partie (%d F pour l'ensemble des constructeurs)" % int(versements))
	await _photo("4_finances_bourse")
	p.aller("ville")
	await _attendre(4)
	p._fin()
	await _attendre(8)
	var tf := _textes(p.calque_fenetres)
	_verifier(faillite or ("Fin 1975 : le bilan" in tf and "Le palmarès de 1975" in tf), "le bilan final est celui de 1975")
	await _photo("2_fin_1975")
	p.fermer_fenetres()

	print("La ville de 1975")
	var mob = carte._mobilier
	var dessins := true
	for nom in ["reverbere_crosse", "reverbere_boule", "feu_potence", "panneau_limitation", "panneau_cedez", "parcmetre", "cabine_alu", "abribus_70",
			"boite_jaune", "corbeille", "banc_beton", "panneau_4x3", "pompe_70", "borne_incendie", "jardiniere", "transformateur"]:
		if not mob.PIEDS.has(nom) or not ResourceLoader.exists("res://assets/mobilier/%s.png" % nom):
			dessins = false
	_verifier(dessins, "les seize objets de la planche de mobilier 1960–1975 sont là")
	mob.vieillir(1961.5)
	var en_61 := {}
	for d in mob.dates:
		if d[0].get_meta("present", true):
			var nm: String = d[0].texture.resource_path.get_file().get_basename()
			en_61[nm] = en_61.get(nm, 0) + 1
	mob.vieillir(1975.0)
	var en_75 := {}
	for d in mob.dates:
		if d[0].get_meta("present", true):
			var nm2: String = d[0].texture.resource_path.get_file().get_basename()
			en_75[nm2] = en_75.get(nm2, 0) + 1
	_verifier(not en_61.has("cabine_alu") and not en_61.has("parcmetre") and not en_61.has("boite_jaune") and en_61.has("cabine") and en_61.has("borne_incendie"),
			"en 1961 : pas encore de parcmètres ni de cabines en aluminium, les premières bornes d'incendie")
	_verifier(en_75.get("parcmetre", 0) >= 3 and en_75.has("cabine_alu") and not en_75.has("cabine") and en_75.has("abribus_70") and not en_75.has("abribus")
			and en_75.has("boite_jaune") and not en_75.has("boite_lettres") and en_75.has("feu_potence") and en_75.has("jardiniere"),
			"en 1975 : parcmètres (%d), cabines en aluminium, abribus neufs, boîtes aux lettres jaunes, feux sur potence, jardinières" % en_75.get("parcmetre", 0))
	_verifier(mob.compte_crosses() > 50 and mob.compte_crosses() < mob.reverberes.size(), "un réverbère sur deux environ est devenu un grand mât à crosse (%d sur %d)" % [mob.compte_crosses(), mob.reverberes.size()])
	# les deux-roues
	var manque := []
	for nom in carte.DEUX_ROUES:
		var tex: Texture2D = load("res://assets/deux_roues/%s.png" % nom)
		if tex == null or tex.get_width() != 2 * int(carte.DEUX_ROUES[nom][0]):
			manque.append(nom)
	_verifier(manque.is_empty() and carte.DEUX_ROUES.size() == 16, "seize deux-roues, deux vues de même largeur dans chaque image")
	var tirages := {1958: {}, 1968: {}, 1975: {}}
	for an in tirages:
		for k in 600:
			var n: String = carte._deux_roues("centre", float(an))
			tirages[an][n] = tirages[an].get(n, 0) + 1
	var neufs := ["solex", "mobylette", "scooter_60", "moto", "velo_course", "mini_velo", "facteur_mobylette", "triporteur_moteur"]
	var avant_61 := 0
	var en_75_n := 0
	for n in neufs:
		avant_61 += int(tirages[1958].get(n, 0))
		en_75_n += int(tirages[1975].get(n, 0))
	_verifier(avant_61 == 0, "aucun deux-roues des années 60 avant 1961")
	_verifier(en_75_n > 360 and not tirages[1975].has("charrette") and not tirages[1975].has("facteur") and tirages[1975].has("moto") and tirages[1975].has("mini_velo"),
			"en 1975, plus de la moitié sont des cyclomoteurs, scooters et motos des années 60 et 70 (%d sur 600) ; plus de charrette ni de facteur à vélo" % en_75_n)
	_verifier(not tirages[1968].has("mini_velo") or tirages[1968]["mini_velo"] < tirages[1975]["mini_velo"], "le mini-vélo et la moto arrivent en 1968 et montent ensuite")
	var Epoque = load("res://jeu/epoque.gd")
	_verifier(Epoque.valeur("antennes", 1975.0) > 0.9 and Epoque.valeur("anciennes", 1966.0) == 0.0 and Epoque.valeur("deux_roues", 1975.0) < Epoque.valeur("deux_roues", 1960.0)
			and is_equal_approx(Epoque.valeur("antennes", 1960.0), 0.40), "le calendrier d'époque va jusqu'en 1975 sans rien changer avant 1960")
	# les bâtiments
	var Ville = load("res://ville/ville.gd")
	var bat := true
	for n in ["m1", "m2", "m3", "m4", "m5"]:
		if not Ville.CENTRE.has(n) or not ResourceLoader.exists("res://assets/batiments/centre_%s.png" % n):
			bat = false
	for n in ["supermarche", "station_70", "college", "agence_bancaire", "pharmacie", "mjc"]:
		if not Ville.EQUIPEMENTS.has(n) or not ResourceLoader.exists("res://assets/batiments/equip_%s.png" % n):
			bat = false
	for n in ["cafe", "boulangerie", "epicerie", "atelier"]:
		if not ResourceLoader.exists("res://assets/batiments/equip_%s_1975.png" % n) or not Ville.EQUIPEMENTS_1975.has(n):
			bat = false
	_verifier(bat, "cinq immeubles, six commerces et services, quatre boutiques de 1975 : dessins et ancres en place")
	carte.viser_quartier("ouvrier", 0.8)
	await _attendre(30)
	await _photo("3_ville_1975")

	print("Sauvegarde")
	var chemin := "user://essai_15a1.json"
	jeu._sauver_dans(chemin)
	jeu.attendre_ecriture()
	jeu.regler_duree(1960)
	jeu.nouvelle_partie("Autre", 3)
	_verifier(jeu.world.end_t == 44 and not jeu.joueur.cote and jeu.joueur.survaleur() == 0.0, "une partie de démonstration après une partie complète : 44 trimestres, valeur comptable")
	var ok: bool = jeu.charger(chemin)
	await _attendre(5)
	_verifier(ok and jeu.world.end_t == 104 and jeu.annee_fin() == 1975 and jeu.joueur.cote, "la partie complète relue garde sa durée et sa cote")
	print("TOUT BON" if echecs == 0 else "%d ÉCHEC(S)" % echecs)
	quit(echecs)
