# 0.14a1 (sous xvfb-run, 1920 × 1200) : les corrections de l'audit de la 0.13a1 — l'accroche des projets de départ,
# le changement d'un terrain avant de lancer, l'étude de marché depuis la conception, les lectures de la carte
# renommées, la part des voitures d'avant-guerre en mode économie, leurs fiches, la date du film de la ville.
extends SceneTree

const E = preload("res://moteur/moteur.gd")
const C = preload("res://moteur/commandes.gd")
const D = preload("res://moteur/D.gd")
const S = preload("res://jeu/style.gd")
const Projets = preload("res://jeu/projets.gd")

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


func _fonder(paire: Array) -> void:
	var ecran = p.ecrans["ville"]
	for q in paire:
		if not ecran.choisis.has(q):
			ecran.choisir_terrain(E.free_lots(jeu.world, q)[0])
	jeu.commande({"cmd": "found", "capacity": 200, "dealers": ecran.choisis.duplicate(), "lots": ecran.lots_choisis.duplicate()}, false)
	ecran.mode_fondation = false
	p._fondation_voiture()


func _essai() -> void:
	if OS.get_cmdline_user_args().size() > 1:
		S.echelle_texte = float(OS.get_cmdline_user_args()[1])
	p = load("res://jeu/principal.tscn").instantiate()
	root.add_child(p)
	p.ville_vive = true
	jeu = root.get_node("Jeu")
	root.get_node("Sons").guide = false
	await _attendre(30)
	p.fermer_fenetres()
	p._fondation_usine()
	jeu.nouvelle_partie("Minerva", 7)
	p._reconstruire_ecrans()
	p._fondation_quartiers()

	print("L'accroche des projets de départ")
	_fonder(["ouvrier", "residentiel"])
	await _attendre(10)
	var conc = p.ecrans["conception"]
	var pr0: Dictionary = conc.projets[0]
	_verifier(p.etape == "fondation_voiture" and not pr0["equilibre"] and pr0["plan"]["net_rode"] < 0.0 and "Aucun projet proposé à l'équilibre" in pr0["mot"],
			"Ouvrier + Résidentiel : aucun projet à l'équilibre, et c'est dit (%s, %d F par trimestre)" % [pr0["mot"], int(pr0["plan"]["net_rode"])])
	var mots: Array = _avec_meta(conc, "mot_projet")
	_verifier(not mots.is_empty() and mots[0].get_meta("mot_projet") == false and mots[0].get_theme_color("font_color") == S.NEGATIF, "le mot du premier projet n'est plus en vert")
	var alertes: Array = _avec_meta(conc, "alerte_equilibre")
	_verifier(alertes.size() == 1 and "aucune des voitures étudiées n'atteint l'équilibre" in alertes[0].get_parsed_text(), "une alerte en clair au-dessus des choix")
	var cartes_hautes := true
	for b in conc.choix.get_child(1).get_children():
		if b is Button and b.custom_minimum_size.y + 0.5 < b.get_child(0).get_child(0).get_combined_minimum_size().y + 26.0:
			cartes_hautes = false
	_verifier(cartes_hautes, "chaque carte de projet a la hauteur de son contenu")
	await _photo("1_aucun_projet_a_l_equilibre")

	print("Changer un terrain avant de lancer")
	var boutons: Array = _avec_meta(conc, "changer_terrain")
	var graine: int = jeu.world.seed
	var lot_garde: String = jeu.lot_de(jeu.joueur, "residentiel")
	_verifier(boutons.size() == 2 and boutons[0].size.y >= 57.0, "deux boutons : changer l'un ou l'autre terrain")
	for b in boutons:
		if b.get_meta("changer_terrain") == "ouvrier":
			b.pressed.emit()
	await _attendre(10)
	var ecran = p.ecrans["ville"]
	_verifier(p.etape == "fondation_quartiers" and jeu.world.seed == graine and jeu.joueur.dealers.is_empty() and jeu.joueur.capacity == 0 and jeu.world.t == 0,
			"retour au choix des terrains : la même ville, la partie refondée")
	_verifier(ecran.choisis == ["residentiel"] and ecran.lots_choisis.get("residentiel", "") == lot_garde, "le terrain gardé est déjà choisi (%s)" % lot_garde)
	await _photo("2_retour_aux_terrains")
	_fonder(["residentiel", "bourgeois"])
	await _attendre(10)
	conc = p.ecrans["conception"]
	pr0 = conc.projets[0]
	_verifier(pr0["equilibre"] and pr0["mot"] == "Meilleur résultat estimé après rodage" and _avec_meta(conc, "alerte_equilibre").is_empty()
			and _avec_meta(conc, "changer_terrain").size() == 2, "Résidentiel + Bourgeois : un projet à l'équilibre, pas d'alerte, les terrains restent révisables (%d F)" % int(pr0["plan"]["net_rode"]))
	_verifier(not "Le plus rentable" in _textes(conc), "« Le plus rentable » a disparu")
	await _photo("3_projet_a_l_equilibre")
	# la même chose sans interface : le module mesuré par tests/diag_ouvertures.gd
	var w2 = load("res://moteur/ia.gd").new_world(7, false, null, false, 44, true, "0.10", 1.0, 1.0, "")
	var j2 = load("res://moteur/types.gd").Company.new("Minerva", false)
	w2.companies.insert(0, j2)
	C.execute(w2, j2, {"cmd": "found", "capacity": 200, "dealers": ["bourgeois", "centre"], "lots": {"bourgeois": E.free_lots(w2, "bourgeois")[0], "centre": E.free_lots(w2, "centre")[0]}})
	var pj: Array = Projets.projets_depart(w2, j2, C.execute(w2, j2, {"cmd": "market_study", "free": true})["rows"], "a")
	_verifier(pj.size() == 2 and pj[0]["ligne"]["body"] == "coupe" and pj[0]["equilibre"] and pj[1]["ligne"]["body"] == "berline" and "de plus en caisse" in pj[1]["mot"],
			"Bourgeois + Centre, graine 7 : coupé en tête, berline en second avec son avantage chiffré (%s)" % (pj[1]["mot"] if pj.size() > 1 else "?"))

	print("L'étude de marché depuis la conception")
	jeu.commande({"cmd": "design_model", "name": "Grand Sport", "body": pr0["ligne"]["body"], "engine": pr0["ligne"]["engine"], "finish": pr0["ligne"]["finish"],
			"options": pr0["ligne"]["options"], "price": pr0["ligne"]["price"], "immediate": true})
	p.ecrans["conception"].premiere = false          # ce que fait l'écran quand la voiture est lancée par son bouton
	p.debut_partie()
	p.fermer_fenetres()
	p.vitesse = 0
	p._avancer(1)
	await _attendre(5)
	p.fermer_fenetres()
	p.aller("conception")
	await _attendre(10)
	conc = p.ecrans["conception"]
	await _photo("4_etude_depuis_la_conception")
	var be: Array = _avec_meta(conc, "commander_etude")
	var caisse: float = jeu.joueur.cash
	var date_avant: String = jeu.etude_date
	_verifier(be.size() == 1 and not be[0].disabled and be[0].size.y >= 57.0 and ("Étude de marché du " + date_avant) in _textes(conc), "le bouton et la date de la dernière étude (%s)" % date_avant)
	be[0].pressed.emit()
	await _attendre(8)
	_verifier(absf(caisse - jeu.joueur.cash - D.STUDY_COST) < 1.0 and jeu.etude_date != date_avant and ("Étude de marché du " + jeu.etude_date) in _textes(conc),
			"commandée d'ici : %d F, datée du %s" % [int(D.STUDY_COST), jeu.etude_date])
	p.aller("ville")
	p.fermer_fenetres()

	print("Les lectures de la carte")
	var noms: String = _textes(p.lectures)
	_verifier("Ventes" in noms and "Production" in noms and "Parts de marché" in noms and not "Commerce" in noms and not "Concurrence" in noms, "Ville, Ventes, Production, Parts de marché (%s)" % noms)
	_verifier(p.lectures.get_global_rect().end.x < root.size.x - 440.0, "la rangée ne passe pas sous la fiche de droite")

	print("Les voitures d'avant-guerre")
	var carte = p.ecrans["ville"].carte
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var vues := {}
	for i in 60:
		var sp := Sprite2D.new()
		carte._habiller_ancienne(sp, "res://assets/voitures/ancienne_berline.png", rng)
		vues[sp.get_meta("fiche")] = true
		sp.free()
	_verifier(vues.size() == 2 and vues.keys().any(func(k): return "1936" in k) and vues.keys().any(func(k): return "1938" in k), "la berline de 1936 a enfin sa fiche (%s)" % " / ".join(vues.keys()))
	# les quotas que la circulation vise, quartier par quartier, pour une flotte de poids 400 (une ville bien équipée)
	jeu.world.t = 0
	jeu.mois = 0
	var qn := [0, 0]
	var qe := [0, 0]
	var parc_avant: Dictionary = jeu.parc
	jeu.parc = {}
	for q in carte._rues:
		jeu.parc[q] = {"essai": 1}
	for q in carte._rues:
		var a: Dictionary = carte.quota_circulation(q, 400.0)
		qn[0] += a["vieilles"]
		qn[1] += a["maxi"]
	root.get_node("Sons").economie = true
	for q in carte._rues:
		var a: Dictionary = carte.quota_circulation(q, 400.0)
		qe[0] += a["vieilles"]
		qe[1] += a["maxi"]
	root.get_node("Sons").economie = false
	jeu.parc = parc_avant
	var part_n: float = float(qn[0]) / maxf(1.0, qn[1])
	var part_e: float = float(qe[0]) / maxf(1.0, qe[1])
	_verifier(qn[0] > 20 and qe[1] < qn[1] and qe[0] < qn[0] and absf(part_e - part_n) < 0.04,
			"en mode économie, les anciennes sont réduites comme les autres : %d sur %d (%d %%), contre %d sur %d (%d %%) en mode normal" % [
			qe[0], qe[1], int(round(100 * part_e)), qn[0], qn[1], int(round(100 * part_n))])
	for q in carte._rues:
		carte._circulation.reduire(q, 0)
	await create_timer(20.0).timeout
	var cn: Dictionary = carte.compte_circulation()
	_verifier(cn["actifs"] > 10 and cn["actifs"] == cn["anciennes"] + cn["marque"] + cn["ville"], "le compte sépare les voitures en route (%d : %d d'avant-guerre, %d de marque, %d de la ville) de celles qui sortent (%d)" % [
			cn["actifs"], cn["anciennes"], cn["marque"], cn["ville"], cn["sortants"]])

	print("Le film de la ville")
	jeu.world.t = 40
	jeu.mois = 0
	await _attendre(10)
	carte._garer()
	var garees_1960 := 0
	for sp in carte._garees:
		if is_instance_valid(sp) and sp.has_meta("ancienne"):
			garees_1960 += 1
	var total_1960: int = carte._garees.size()
	p.film_ville()
	await _attendre(6)
	var garees_film := 0
	for sp in carte._garees:
		if is_instance_valid(sp) and sp.has_meta("ancienne"):
			garees_film += 1
	var cc: Dictionary = carte.compte_circulation()
	_verifier(carte._an_film == 1950 and carte.avancement_film() < 0.1 and carte.anciennes_du_quartier("centre", carte.annee_montree()) > carte.anciennes_du_quartier("centre", 1960.0),
			"le film commence en 1950 pour la circulation aussi (année %.1f)" % carte.annee_montree())
	_verifier(cc["actifs"] <= 16 and garees_film * 2 >= carte._garees.size() and garees_1960 * 4 <= maxi(total_1960, 1),
			"les rues se vident au début du film et les parkings reviennent à 1950 (%d d'avant-guerre sur %d, contre %d sur %d en 1960 ; %d voitures en route)" % [garees_film, carte._garees.size(), garees_1960, total_1960, cc["actifs"]])
	p.contempler(false)
	await _attendre(8)
	_verifier(carte._an_film == -1 and carte._croissance.tau_force < 0.0 and absf(carte.annee_montree() - 1960.0) < 0.3, "le film arrêté, la ville revient à sa date")

	print("Les goûts de la ville")
	p.fermer_fenetres()
	p._fondation_usine()
	jeu.nouvelle_partie("Minerva", 7, "ateliers")
	p._reconstruire_ecrans()
	p._fondation_quartiers()
	await _attendre(10)
	var ind = D.DISTRICT["industriel"]
	var i_ut: int = D.ATTRS.find("utilite")
	_verifier(jeu.world.visage == "ateliers" and jeu.world.poids_de(ind)[i_ut] > ind.w[i_ut] and "l'utilité écrase tout le reste" in jeu.phrase_visage(),
			"ville d'ateliers : l'utilité pèse plus dans le quartier industriel, et la fondation le dit")
	await _photo("5_ville_d_ateliers")
	_fonder(["centre", "industriel"])
	await _attendre(10)
	conc = p.ecrans["conception"]
	_verifier(conc.projets[0]["ligne"]["body"] == "utilitaire" and conc.projets[0]["equilibre"], "Centre + Industriel : ici le premier projet est un utilitaire (%s, %d F par trimestre)" % [conc.projets[0]["ligne"]["body"], int(conc.projets[0]["plan"]["net_rode"])])
	await _photo("6_utilitaire_en_ville_d_ateliers")
	jeu.nouvelle_partie("Minerva", 7)
	_verifier(jeu.world.poids.is_empty() and jeu.phrase_visage() == "", "la ville de référence n'a ni visage ni goûts")

	print("TOUT BON" if echecs == 0 else "%d ÉCHEC(S)" % echecs)
	quit(1 if echecs else 0)
