# 0.9a4 dans l'interface, avec affichage (sous xvfb-run sans écran) : leçons du guide après la première année (coups
# bas, hall trop petit, atelier, service de sécurité), cartes du Salon de l'automobile et du rallye, compte de résultat.
# Code de sortie : nombre d'échecs.
extends SceneTree

const D = preload("res://moteur/D.gd")
const E = preload("res://moteur/moteur.gd")
const R = preload("res://moteur/reseau.gd")
const O = preload("res://moteur/offres.gd")

var echecs := 0
var p
var jeu


func _initialize() -> void:
	_essai.call_deferred()


func _verifier(cond: bool, quoi: String) -> void:
	print(("  ok      " if cond else "  ÉCHEC   ") + quoi)
	if not cond:
		echecs += 1


func _attendre(n: int = 3) -> void:
	for i in n:
		await process_frame


func _textes(racine: Node) -> String:
	var out := ""
	for e in racine.get_children():
		if e is CanvasItem and not e.is_visible_in_tree():
			continue
		if e is RichTextLabel:
			out += e.get_parsed_text() + "\n"
		elif e is Label:
			out += e.text + "\n"
		elif e is Button:
			out += e.text + "\n"
		out += _textes(e)
	return out


func _boutons(racine: Node, debut: String) -> Array:
	return racine.find_children("*", "Button", true, false).filter(func(b): return b.text.begins_with(debut) and b.is_visible_in_tree())


func _poser(o: Dictionary) -> Dictionary:
	var w = jeu.world
	w.offres = w.offres.filter(func(x): return x["company"] != jeu.joueur.name)
	w.offre_seq += 1
	o["id"] = w.offre_seq
	o["company"] = jeu.joueur.name
	o["t"] = w.t
	o["expire"] = w.t + 1
	w.offres.append(o)
	return o


func _essai() -> void:
	p = load("res://jeu/principal.tscn").instantiate()
	root.add_child(p)
	p.ville_vive = true
	jeu = root.get_node("Jeu")
	root.get_node("Sons").guide = true
	await _attendre(30)
	p.fermer_fenetres()
	p._fondation_usine()
	jeu.nouvelle_partie("Minerva", 7)
	p._fondation_quartiers()
	var ville = p.ecrans["ville"]
	ville.choisir_terrain(E.free_lots(jeu.world, "residentiel")[0])
	ville.choisir_terrain(E.free_lots(jeu.world, "bourgeois")[0])
	jeu.commande({"cmd": "found", "capacity": 200, "dealers": ville.choisis.duplicate(), "lots": ville.lots_choisis.duplicate()})
	ville.mode_fondation = false
	ville.carte.surlignes = []
	jeu.commande({"cmd": "design_model", "name": "Familiale", "body": "break", "engine": "4s", "finish": "eco", "price": 6040, "immediate": true})
	p.debut_partie()
	p.fermer_fenetres()
	var c = jeu.joueur
	_verifier(jeu.world.regles == jeu.REGLES and jeu.world.variete_active() and jeu.lecons and jeu.guide_etape == 0, "nouvelle partie en règles 0.9d, guide et leçons actifs")
	c.cash += 4000000.0
	jeu.commande({"cmd": "design_model", "name": "Puce", "body": "citadine", "engine": "bi", "finish": "eco", "price": 3900})
	for i in 6:
		jeu.trimestre_suivant()
		await _attendre()
		p.fermer_fenetres()
		jeu.world.offres = jeu.world.offres.filter(func(x): return x["company"] != c.name)
	p._guide_maj()
	await _attendre()
	_verifier(jeu.guide_etape == -1 and jeu.lecons, "la première année passée, le guide pas à pas se retire ; les leçons restent")

	print("Leçons")
	jeu.commande({"cmd": "design_model", "name": "Grand Large", "body": "berline", "engine": "4m", "finish": "luxe", "price": 11500})
	for i in 2:
		jeu.trimestre_suivant()
		await _attendre()
		p.fermer_fenetres()
		jeu.world.offres = jeu.world.offres.filter(func(x): return x["company"] != c.name)
	p._guide_maj()
	await _attendre()
	var txt := _textes(p.bandeau_guide)
	_verifier(jeu.world.t == 8 and p.bandeau_guide.visible and "À SAVOIR" in txt and "dossier" in txt.to_lower() and _boutons(p.bandeau_guide, "Ouvrir le dossier").size() == 1,
			"1952 : le guide revient pour les coups bas")
	_boutons(p.bandeau_guide, "Ouvrir le dossier")[0].pressed.emit()
	await _attendre()
	_verifier("Dossier " in _textes(p.calque_fenetres) and jeu.lecons_vues.has("dossier"), "le bouton ouvre le dossier du premier concurrent ; la leçon est donnée")
	p.fermer_fenetres()
	for i in 3:
		jeu.trimestre_suivant()
		await _attendre()
		p.fermer_fenetres()
		jeu.world.offres = jeu.world.offres.filter(func(x): return x["company"] != c.name)
	p._guide_maj()
	await _attendre()
	txt = _textes(p.bandeau_guide)
	_verifier(c.active_models().size() == 3 and p.bandeau_guide.visible and "Un hall trop petit pour la gamme" in txt and "catalogue" in txt, "trois modèles pour deux places : la leçon du hall")
	_boutons(p.bandeau_guide, "Gérer la concession")[0].pressed.emit()
	await _attendre()
	_verifier("Concession — " in _textes(p.calque_fenetres) and jeu.lecons_vues.has("hall"), "le bouton ouvre la concession concernée")
	p.fermer_fenetres()
	p._lecon_cle = ""
	p._guide_maj()
	await _attendre()
	txt = _textes(p.bandeau_guide)
	var atelier: bool = "s'entretiennent ailleurs" in txt
	if atelier:
		_boutons(p.bandeau_guide, "J'ai compris")[0].pressed.emit()
		await _attendre()
	_verifier(atelier == jeu.lecons_vues.has("atelier"), "la leçon de l'atelier vient quand un atelier se paierait (%s ici) ; « J'ai compris » la referme" % ("donnée" if atelier else "pas encore"))
	jeu.lecons_vues["atelier"] = true
	c.cash += 30000000.0
	p._lecon_cle = ""
	p._guide_maj()
	await _attendre()
	txt = _textes(p.bandeau_guide)
	_verifier("En tête, donc visé" in txt and "service de sécurité" in txt, "en tête des valeurs : la leçon du service de sécurité")
	_boutons(p.bandeau_guide, "Ne plus rien m'expliquer")[0].pressed.emit()
	await _attendre()
	_verifier(not jeu.lecons and not p.bandeau_guide.visible, "« Ne plus rien m'expliquer » arrête les leçons")
	_verifier(jeu.sauver() and jeu.charger() and not jeu.lecons and jeu.lecons_vues.has("dossier"), "la sauvegarde garde les leçons données")

	print("Salon et rallye")
	c = jeu.joueur                # la reprise a recréé l'entreprise
	var o := _poser(O._salon(jeu.world, c) if not O._salon(jeu.world, c).is_empty() else {"type": "salon", "qui": "directrice", "cout": 64000.0, "notoriete": 0.04, "nouveaute": ""})
	p._fenetre_offre(o)
	await _attendre()
	txt = _textes(p.calque_fenetres)
	_verifier("Salon de l'automobile" in txt and "Notoriété" in txt and "de marge en plus" in txt, "carte du Salon : notoriété avant et après, gain attendu")
	p.fermer_fenetres()
	o = _poser({"type": "rallye", "qui": "ingenieur", "modele": "Familiale", "body": "break", "rival": "Adler", "epreuve": "Rallye des Cols", "cout": 48000.0, "p_abandon": 0.2, "p_victoire": 0.4})
	p._fenetre_offre(o)
	await _attendre()
	txt = _textes(p.calque_fenetres)
	_verifier("Rallye des Cols" in txt and "Victoire de classe : 40 %" in txt and "Abandon sur panne : 20 %" in txt and "d'Adler" in txt, "carte du rallye : les trois issues et leurs chances")
	var rep: float = c.reputation
	var aw: float = c.awareness
	var r: Dictionary = jeu.commande({"cmd": "offer_accept", "offer": o["id"]})
	_verifier(r["ok"] and (c.reputation != rep or c.awareness != aw) and "Rallye des Cols" in r["message"], "accepté : %s" % r["message"])
	p.fermer_fenetres()
	jeu.trimestre_suivant()
	await _attendre()
	p.fermer_fenetres()
	p.aller("finances")
	await _attendre()
	_verifier("Salon et compétition" in _textes(p.ecrans["finances"]), "compte de résultat : la ligne « Salon et compétition »")
	_verifier("Salon et rallye" in JSON.stringify(p.GUIDE), "le guide du joueur explique le Salon et le rallye")

	print("Saisons")
	p.aller("ville")
	await _attendre()
	var carte = p.ecrans["ville"].carte
	var vues := {}
	for i in 4:
		jeu.trimestre_suivant()
		await _attendre()
		p.fermer_fenetres()
		await _attendre(3)
		vues[jeu.world.t % 4] = [carte.saison, carte.meteo.genre, carte._mobilier.allumes, p.stats["reste"].text, carte._sol_saison.enneige, carte._sol_saison.mouille,
				carte.ville.sol.enneige, carte._pietons.abrites, carte._sol_saison.feuillage, carte._plage.ouverte]
	_verifier(vues[0][0] == "hiver" and vues[1][0] == "printemps" and vues[2][0] == "ete" and vues[3][0] == "automne", "un trimestre, une saison : hiver, printemps, été, automne")
	_verifier(vues[0][1] == "neige" and vues[3][1] == "pluie" and vues[1][1] == "" and vues[2][1] == "", "neige en hiver, pluie en automne, rien au printemps ni en été")
	_verifier(vues[0][2] and vues[3][2] and not vues[1][2] and not vues[2][2] and carte._mobilier.reverberes.size() > 300, "les réverbères s'allument en automne et en hiver (%d réverbères)" % carte._mobilier.reverberes.size())
	_verifier(String(vues[2][3]).begins_with("Été · trimestre") and String(vues[0][3]).begins_with("Hiver · "), "la saison est écrite sous la date (« %s »)" % vues[2][3])
	_verifier(vues[0][4] and vues[0][6] and not vues[1][4] and not vues[2][4] and not vues[3][4], "la neige tient au sol et sur les toits en hiver, et seulement en hiver")
	_verifier(vues[3][5] and not vues[0][5] and not vues[1][5] and not vues[2][5], "des flaques le long des caniveaux en automne, et seulement en automne")
	_verifier(vues[3][7] and not vues[0][7] and not vues[2][7] and carte._pietons.parapluies.size() > 300, "sous la pluie, les passants ouvrent leur parapluie (%d parapluies)" % carte._pietons.parapluies.size())
	_verifier(vues[0][8] == "hiver" and vues[1][8] == "printemps" and vues[2][8] == "ete" and vues[3][8] == "automne" and carte._sol_saison.arbres > 200,
			"les feuillages suivent la saison (%d arbres et bosquets)" % carte._sol_saison.arbres)
	_verifier(vues[2][9] and not vues[0][9] and not vues[1][9] and not vues[3][9] and carte._plage.serviettes > 30 and carte._plage.parasols > 5 and carte._plage.nageurs > 10,
			"la plage en été seulement : %d serviettes, %d parasols, %d nageurs" % [carte._plage.serviettes, carte._plage.parasols, carte._plage.nageurs])
	var lg = carte._large
	var voiliers: Array = lg.bateaux.filter(func(b): return b["genre"] == "voilier")
	_verifier(lg.bateaux.size() == 3 and voiliers.size() == 2 and not voiliers[0]["noeud"].visible and lg.bateaux[0]["noeud"].visible, "au large : un chalutier toute l'année, deux voiliers à la belle saison (rentrés en automne)")
	_verifier(lg.vagues != null and lg.vagues.houle > 1.0 and lg.vagues.rive < lg.vagues.large, "la mer a ses vagues, plus fortes à la mauvaise saison")
	var mer: bool = true
	for b in lg.bateaux:
		mer = mer and b["u"] >= lg._u_min and b["u"] <= lg._u_max and b["v"] >= lg._v_min - 0.01 and b["v"] <= lg._v_max + 0.01
	_verifier(mer, "les bateaux restent sur la mer dessinée")
	root.get_node("Sons").saisons = false
	await _attendre(3)
	lg._attente = 0.0
	lg.avancer(0.1)
	lg.avancer(0.1)
	_verifier(lg.avion.visible and not lg._vol.is_empty() and voiliers[0]["noeud"].visible, "par beau temps, un avion de tourisme traverse le ciel, et les voiliers sortent")
	lg._vol["fin"] = 0.01
	lg.avancer(0.1)
	_verifier(not lg.avion.visible and lg._attente >= 40.0, "le vol fini, le prochain attend de quarante secondes à une minute et demie")
	_verifier(carte.saison == "" and carte.meteo.genre == "" and not carte._mobilier.allumes, "réglage décoché : ni météo ni réverbères allumés")
	_verifier(not carte._sol_saison.enneige and not carte._sol_saison.mouille and carte._sol_saison.feuillage == "" and not carte._plage.ouverte, "ni neige ni flaques, arbres d'origine, plage vide")
	root.get_node("Sons").saisons = true
	await _attendre(3)

	print("Chronique : ce que l'événement de l'année montre en ville")
	var t_avant: int = jeu.world.t
	var ch = carte._chronique
	jeu.world.t = D.qidx(1950, 3)
	await _attendre(3)
	_verifier(carte.decors == ["pavoise"] and ch.actifs["pavoise"] and ch.guirlandes > 40 and ch.groupes["pavoise"][0].visible, "été 1950 : la ville pavoise (%d guirlandes)" % ch.guirlandes)
	jeu.world.t = D.qidx(1952, 3)
	await _attendre(3)
	lg._vol = {}
	lg._attente = 0.0
	lg.avancer(0.1)
	lg.avancer(0.1)
	_verifier(not ch.actifs["pavoise"] and lg.meeting and lg.avion.visible and lg.ailiers[0].visible and lg.ailiers[1].visible, "été 1952 : les fanions sont rangés, une patrouille de trois avions passe")
	lg._vol["fin"] = 0.01
	lg.avancer(0.1)
	_verifier(not lg.ailiers[0].visible and lg._attente <= 9.0, "pendant le meeting, les passages se suivent de près")
	jeu.world.t = D.qidx(1953, 3)
	await _attendre(3)
	_verifier(ch.actifs["greve"] and ch.piquets >= 22 and ch._usines["usine_joueur"].visible, "été 1953 : un piquet de grève devant l'usine (%d grévistes en ville)" % ch.piquets)
	jeu.world.t = D.qidx(1954, 1)
	await _attendre(3)
	_verifier(carte._sol_saison.gele and carte.meteo.dense and lg.gel and not ch.actifs["greve"], "hiver 1954 : neige épaisse, il neige dru, la mer prend au bord")
	jeu.world.t = D.qidx(1955, 1)
	await _attendre(3)
	_verifier(not carte._sol_saison.gele and not carte.meteo.dense and not lg.gel and carte._sol_saison.enneige, "hiver 1955 : un hiver ordinaire")
	jeu.world.t = D.qidx(1956, 3)
	await _attendre(3)
	_verifier(carte._plage.foule and carte._plage.ouverte and carte._plage.en_plus > 40, "été 1956 : la plage est bondée (%d serviettes de plus)" % carte._plage.en_plus)
	jeu.world.t = D.qidx(1957, 1)
	await _attendre(3)
	_verifier(carte._trafic < 1.0, "début 1957 : essence rationnée, la circulation est réduite")
	jeu.world.t = D.qidx(1957, 3)
	await _attendre(3)
	_verifier(carte._trafic == 1.0 and carte._plage.foule, "été 1957 : les voitures reviennent, la plage reste courue")
	jeu.world.t = D.qidx(1960, 3)
	await _attendre(3)
	var pl = ch.peloton
	_verifier(ch.actifs["course"] and pl != null and pl.visible and ch.spectateurs > 100 and pl.coureurs.size() == 41, "été 1960 : la course cycliste, %d spectateurs sur la promenade" % ch.spectateurs)
	pl.attente = 0.05
	pl.avancer(0.1, true)
	pl.avancer(1.0, true)
	_verifier(pl.attente <= 0.0 and pl.tete > pl.v0, "le peloton roule sur le front de mer")
	jeu.world.regles = "0.9d"
	await _attendre(3)
	_verifier(carte.decors.is_empty() and not ch.actifs["course"], "partie en règles 0.9d : aucun décor de chronique")
	jeu.world.regles = jeu.REGLES
	jeu.world.chron_t = -99
	jeu.world.t = t_avant
	await _attendre(3)

	print("Sauvegarde automatique")
	jeu.attendre_ecriture()            # 0.10a18 : écrite en tâche de fond
	_verifier(FileAccess.file_exists(jeu.FICHIER_AUTO), "chaque trimestre joué est sauvegardé automatiquement")
	var t_auto: int = jeu.world.t
	jeu.charger()
	var t_manuel: int = jeu.world.t
	_verifier(t_manuel < t_auto, "« Charger » reprend la sauvegarde du joueur (%s), pas l'automatique" % jeu.world.date())
	OS.delay_msec(1100)
	jeu.charger(jeu.FICHIER_AUTO)
	jeu.sauver_auto()
	_verifier(jeu.fichier_recent() == jeu.FICHIER_AUTO and jeu.world.t == t_auto, "l'écran titre reprend la plus récente des deux : ici l'automatique")
	p._charger(true)
	await _attendre()
	_verifier(jeu.world.t == t_auto and p.etape == "jeu", "« Reprendre » repart du dernier trimestre joué")
	p.aller("usine")
	await _attendre()
	p._concession(E.dealer_keys(jeu.joueur)[0])
	await _attendre()
	p.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await _attendre()
	var une: bool = p.calque_fenetres.get_child_count() == 0 and p.fenetre_ouverte == "usine"
	p.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await _attendre()
	_verifier(une and p.fenetre_ouverte == "", "« retour » de la tablette : ferme la fenêtre, puis revient à la ville, sans quitter")
	p.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await _attendre()
	_verifier("Options" in _textes(p.calque_fenetres) and jeu.world != null, "« retour » sur la ville : la fenêtre Options s'ouvre, toujours sans quitter")
	p.fermer_fenetres()

	print("Deuxième concession dans un quartier")
	var vil = p.ecrans["ville"]
	var qk: String = jeu.joueur.dealers[0]
	var libres: Array = E.free_lots(jeu.world, qk)
	if libres.is_empty():
		qk = jeu.joueur.dealers[1]
		libres = E.free_lots(jeu.world, qk)
	_verifier(not libres.is_empty(), "un terrain libre dans un quartier déjà servi (%s)" % qk)
	if not libres.is_empty():
		jeu.joueur.cash += 1000000.0
		p.aller("ville")
		vil.selection = "lot:" + libres[0]
		vil.rafraichir()
		await _attendre()
		var bd := _boutons(vil, "Ouvrir une deuxième concession")
		_verifier(bd.size() == 1 and not bd[0].disabled, "le terrain propose « Ouvrir une deuxième concession »")
		if bd.size() == 1:
			bd[0].pressed.emit()
			await _attendre(4)
			_verifier(jeu.joueur.annexes.size() == 1 and jeu.occupant(libres[0]) == jeu.joueur and vil.carte._concessions.has(libres[0]), "elle est ouverte et dessinée sur la carte")
			vil.selection = "lot:" + libres[0]
			vil.rafraichir()
			await _attendre()
			var bf := _boutons(vil, "Fermer cette concession")
			_verifier(bf.size() == 1, "son panneau propose de la fermer, elle seule")

	print("Campagnes")
	jeu.joueur.cash += 500000.0
	var mq: String = jeu.joueur.active_models()[0].base_name
	var r_c1 = jeu.commande({"cmd": "campaign_start", "type": "affiches", "duree": 2})
	var r_c2 = jeu.commande({"cmd": "campaign_start", "type": "portes_ouvertes", "duree": 1, "cible": jeu.joueur.dealers[0]})
	var carte2 = p.ecrans["ville"].carte
	carte2._pub_t = 1.0
	await _attendre(3)
	var pub = carte2._publicite
	_verifier(r_c1["ok"] and r_c2["ok"] and pub.affiches != null and pub.affiches.visible and pub.nb_affiches > 20 and pub.fanions.has(jeu.joueur.dealers[0]), "affiches dans les rues (%d) et fanions devant la concession" % (pub.nb_affiches if pub.affiches else 0))
	p.aller("publicite")               # 0.10a18 : onglet « Publicité et image »
	await _attendre()
	var tr := _textes(p)
	_verifier("Lancer une campagne" in tr and "Affiches en ville" in tr and "encore 2 trim." in tr, "la fenêtre Concessions montre les campagnes en cours et à lancer")
	var arr := _boutons(p, "Arrêter")
	if not arr.is_empty():
		arr[0].pressed.emit()
		await _attendre()
	_verifier(jeu.joueur.campagnes.size() == 1, "« Arrêter » arrête une campagne")
	jeu.joueur.campagnes.clear()
	carte2._pub_t = 1.0
	await _attendre(3)
	p.aller("ville")
	await _attendre()

	print("Équipes de recherche")
	p.aller("recherche")
	await _attendre()
	var be := _boutons(p, "Embaucher une équipe")
	_verifier(be.size() == 1, "le bureau d'études propose d'embaucher une équipe")
	if be.size() == 1:
		be[0].pressed.emit()
		await _attendre()
		_verifier(jeu.joueur.labos.size() == 1 and "Équipe 2" in _textes(p), "l'équipe 2 est là, avec son programme à choisir")
		var b2 := _boutons(p, "Équipe 2")
		if not b2.is_empty():
			b2[0].pressed.emit()
			await _attendre()
		_verifier(jeu.joueur.labos[0]["tech"] != "", "« Équipe 2 » sur une carte lui confie le programme (%s)" % jeu.joueur.labos[0]["tech"])
		jeu.joueur.labos.clear()
	p.aller("ville")
	await _attendre()

	print("Équipe et ville")
	p._annuaire()
	await _attendre()
	var ta := _textes(p.calque_fenetres)
	var i_ville := ta.find("En ville")
	_verifier(ta.find("Votre équipe") >= 0 and i_ville > 0 and ta.find("Jacques Morel") > i_ville and ta.find("Paul Duhamel") > i_ville and ta.find("Henri Delcourt") < i_ville,
			"le maire et le banquier sont « en ville », pas dans « votre équipe »")
	var i_cons := ta.find("Vos conseils")
	_verifier(i_cons > 0 and i_cons < i_ville and ta.find("Odette Marchal") > i_cons and ta.find("Étienne Vandamme") > i_cons and ta.find("Armand Bertin") < i_cons and ta.find("Pierre Lambert") < i_cons and ta.find("Pierre Lambert") > 0,
			"publicitaire, avocat et détective dans « Vos conseils » ; chef du style et pilote dans l'équipe")
	var i_vic := ta.find("Victor Lenoir")
	_verifier(i_vic > 0 and i_vic < i_ville and ta.find("Détective privé") > 0 and (ta.find("service de sécurité") > 0 or ta.find("sécurité veille") > 0), "le détective est dans l'équipe et fait le point sur la sécurité")
	p.fermer_fenetres()
	var Pg = load("res://jeu/personnages.gd")
	# crise financière : le banquier compte les trimestres au-dessus de la ligne de crédit
	var j0 = jeu.joueur
	var dette_av: float = j0.debt
	j0.debt = j0.credit_line() + 120000.0
	j0.over_limit = 3
	var va: Dictionary = jeu.voix.duplicate(true)
	var dits0: Array = Pg.paroles({"nouvelles": []}, jeu)
	_verifier(dits0.size() >= 1 and dits0[0][0] == "banquier" and "Dernier trimestre avant la faillite" in dits0[0][1], "3e trimestre au-dessus de la ligne : le banquier annonce le dernier trimestre")
	jeu.voix = va
	# l'automatique ne remplace jamais le dernier état jouable par une faillite
	jeu.sauver_auto()
	var avant_auto := FileAccess.get_file_as_string(jeu.FICHIER_AUTO)
	j0.bankrupt = true
	jeu.sauver_auto()
	_verifier(FileAccess.get_file_as_string(jeu.FICHIER_AUTO) == avant_auto and FileAccess.file_exists(jeu.dossier_partie() + "/fin.json"), "faillite : la sauvegarde automatique garde le dernier état jouable, la fin va à part")
	j0.bankrupt = false
	j0.over_limit = 0
	j0.debt = dette_av
	var voix_av: Dictionary = jeu.voix.duplicate(true)
	var dits: Array = Pg.paroles({"nouvelles": ["Notre usine a été sabotée par des hommes d'Adler : elle tournera au ralenti ce trimestre, et il faut payer la remise en état."]}, jeu)
	_verifier(dits.size() >= 1 and dits[0][0] == "detective" and "sabot" in dits[0][1], "un sabotage subi : le détective en parle à la fin du trimestre")
	jeu.voix = voix_av
	dits = Pg.paroles({"nouvelles": ["SCANDALE À LA MAIRIE : %s a glissé une enveloppe au maire. Amende de 100 000 F, et la faveur s'arrête là." % jeu.joueur.name]}, jeu)
	_verifier(dits.size() >= 1 and dits[0][0] == "avocat", "un scandale à la mairie : l'avocat en parle")
	jeu.voix = voix_av
	for id in ["publicitaire", "styliste", "avocat", "pilote", "detective"]:
		_verifier(Pg.etat(id, jeu) != "" and ResourceLoader.exists(Pg.portrait(id)), "%s : un point de situation et un portrait" % Pg.nom(id))
	_verifier(Pg.qui_offre({"type": "rallye", "qui": "ingenieur"}, jeu.world) == "pilote" and Pg.qui_offre({"type": "salon", "qui": "directrice"}, jeu.world) == "publicitaire", "le pilote apporte les rallyes, la publicitaire le Salon")

	print("Journal")
	_verifier(jeu.journaux.size() >= 3 and String(jeu.journaux[-1].get("titre", "")) != "", "L'Écho de l'Automobile : un numéro par trimestre (%d, dernier : « %s »)" % [jeu.journaux.size(), jeu.journaux[-1].get("titre", "") if not jeu.journaux.is_empty() else ""])
	var titres := {}
	for x in jeu.journaux:
		titres[x["titre"]] = true
	_verifier(titres.size() >= mini(3, jeu.journaux.size()), "les unes changent d'un numéro à l'autre (%d titres différents)" % titres.size())
	p.journal()
	await _attendre()
	var txj := _textes(p.calque_fenetres)
	_verifier("L'ÉCHO DE L'AUTOMOBILE" in txj and String(jeu.journaux[-1]["titre"]) in txj and "Les ventes du trimestre" in txj, "la une s'ouvre : manchette, gros titre, classement")
	_boutons(p.calque_fenetres, "‹ Numéro précédent")[0].pressed.emit()
	await _attendre()
	txj = _textes(p.calque_fenetres)
	_verifier(("N° %d" % int(jeu.journaux[-2]["n"])) in txj, "on feuillette les anciens numéros")
	p.fermer_fenetres()

	print("Sauvegardes")
	jeu.sauver_auto()
	_verifier(jeu.sauver_emplacement(2) and FileAccess.file_exists(jeu.fichier_emplacement(2) + ".fiche.json"), "sauvegarde dans l'emplacement 2, avec sa fiche")
	var fi2: Dictionary = jeu.fiche_de(jeu.fichier_emplacement(2))
	_verifier(fi2.get("nom", "") == jeu.joueur.name and fi2.get("date", "") == jeu.world.date() and fi2.has("valeur"), "la fiche dit la marque, la date et la valeur")
	_verifier(not jeu.automatiques(jeu.dossier_partie()).is_empty(), "la partie a ses sauvegardes automatiques dans son propre dossier")
	p._sauvegardes()
	await _attendre()
	var txs := _textes(p.calque_fenetres)
	_verifier("Emplacement 2" in txs and "Emplacement 3" in txs and "Vide" in txs and "Cette partie : sauvegardes automatiques" in txs, "le gestionnaire montre les emplacements et les automatiques")
	var date_av: String = jeu.world.date()
	var t_av2: int = jeu.world.t
	var bchg: Array = _boutons(p.calque_fenetres, "Charger")
	bchg[1].pressed.emit()
	bchg[1].pressed.emit()
	await _attendre(20)
	_verifier(jeu.world.date() == date_av and jeu.world.t == t_av2, "on recharge l'emplacement 2 (%s)" % jeu.world.date())
	jeu.supprimer_sauvegarde(jeu.fichier_emplacement(2))
	_verifier(not FileAccess.file_exists(jeu.fichier_emplacement(2)), "et on peut le supprimer")
	vil = p.ecrans["ville"]
	p.fermer_fenetres()

	print("Ville plein écran")
	var sons0 = root.get_node("Sons")
	sons0.cote_ouvert = false
	p._maj_cote()
	_verifier(not p.cote_defile.visible and p.cote_replie.visible and ("à votre attention" in p.cote_replie.text or "Bureau" in p.cote_replie.text), "la colonne se replie en un bouton (%s)" % p.cote_replie.text)
	p.cote_replie.pressed.emit()
	await _attendre()
	_verifier(p.cote_defile.visible and not p.cote_replie.visible and sons0.cote_ouvert, "et se rouvre d'un clic")
	p.contempler(true)
	await _attendre()
	_verifier(p.contemplation and not p.barre.visible and not p.barre_bas.visible and not p.cote_defile.visible and p._sortie_contemplation.visible, "« Contempler » : la ville seule")
	var echap := InputEventAction.new()
	echap.action = "ui_cancel"
	echap.pressed = true
	p._unhandled_input(echap)
	await _attendre()
	_verifier(not p.contemplation and p.barre.visible and p.barre_bas.visible and p.cote_defile.visible, "Échap ramène l'interface")

	print("Options")
	_verifier(_boutons(p, "☰").size() == 1 and _boutons(p, "Sauver").is_empty() and _boutons(p, "Charger").is_empty(), "la barre n'a plus qu'un bouton Options (plus de Sauver ni de Charger)")
	var ev := InputEventAction.new()
	ev.action = "ui_cancel"
	ev.pressed = true
	p._unhandled_input(ev)
	await _attendre()
	var txo := _textes(p.calque_fenetres)
	_verifier("Sauvegarder la partie" in txo and "Charger votre sauvegarde" in txo and "Saisons sur la ville" in txo and "Menu principal" in txo and "Guide du joueur" in txo, "Échap ouvre les options : sauvegarde, chargement, son, saisons, guide, menu")
	_boutons(p.calque_fenetres, "Sauvegarder la partie")[0].pressed.emit()
	await _attendre()
	_verifier(("Partie sauvegardée : %s." % jeu.world.date()) in _textes(p.calque_fenetres), "« Sauvegarder » le confirme dans la fenêtre")
	var t_sauve: int = jeu.world.t
	jeu.trimestre_suivant()
	await _attendre(3)
	p.fermer_fenetres()
	p._options()
	await _attendre()
	var bch: Button = _boutons(p.calque_fenetres, "Charger votre sauvegarde")[0]
	bch.pressed.emit()
	await _attendre()
	_verifier(jeu.world.t == t_sauve + 1 and bch.text.begins_with("Confirmer"), "« Charger » demande confirmation d'abord")
	bch.pressed.emit()
	await _attendre(3)
	_verifier(jeu.world.t == t_sauve and p.etape == "jeu", "puis reprend la sauvegarde (%s)" % jeu.world.date())
	p._unhandled_input(ev)
	await _attendre()
	p._unhandled_input(ev)
	await _attendre()
	_verifier(p.calque_fenetres.get_child_count() == 0, "Échap referme la fenêtre ouverte")
	p._ecran_titre()
	await _attendre()
	txo = _textes(p.calque_fenetres)
	_verifier("Options : son, saisons" in txo and not "Couper / remettre" in txo, "l'écran titre renvoie aux options pour le son et les saisons")
	_boutons(p.calque_fenetres, "Options : son")[0].pressed.emit()
	await _attendre()
	txo = _textes(p.calque_fenetres)
	_verifier("Couper / remettre" in txo and not "Sauvegarder la partie" in txo and "Retour au menu" in txo, "depuis le titre : son et saisons, sans sauvegarde")
	var sons = root.get_node("Sons")
	_boutons(p.calque_fenetres, "Afficher les images")[0].button_pressed = true
	await _attendre(40)
	_verifier(sons.fps and p.compteur_fps != null and p.compteur_fps.visible and p.compteur_fps.text.contains("images/s"), "le compteur d'images par seconde s'affiche (%s)" % (p.compteur_fps.text if p.compteur_fps else "—"))
	_boutons(p.calque_fenetres, "Afficher les images")[0].button_pressed = false
	await _attendre()
	_verifier(not sons.fps and not p.compteur_fps.visible, "et se retire")
	_boutons(p.calque_fenetres, "Mode économie")[0].button_pressed = true
	await _attendre()
	_verifier(sons.economie, "la case « Mode économie » s'enregistre")
	var cte = p.ecrans["ville"].carte if p.ecrans.has("ville") and is_instance_valid(p.ecrans["ville"]) else null
	if cte != null:
		cte._process(0.016)
		var gens: Array = cte._pietons.gens
		_verifier(cte._economie and cte._pietons.economie and gens.size() > 10 and not gens[1]["sp"].visible, "la ville passe en mode économie : un passant sur deux disparaît")
		_verifier(cte._mobilier.economie and cte._sol_saison.economie, "réverbères sans halo, saisons allégées")
	_boutons(p.calque_fenetres, "Mode économie")[0].button_pressed = false
	await _attendre()
	if cte != null:
		cte._process(0.016)
		_verifier(not cte._economie and not cte._pietons.economie, "et revient à la ville complète")
	_verifier(not sons.economie, "case décochée")
	var nfen: int = p.calque_fenetres.get_child_count()
	p.proposer_economie(19.6)
	await _attendre()
	txo = _textes(p.calque_fenetres)
	_verifier("environ 20 images par seconde" in txo and sons.economie_proposee, "sur un appareil qui peine, le mode économie est proposé")
	_boutons(p.calque_fenetres, "Activer le mode économie")[0].pressed.emit()
	await _attendre()
	_verifier(sons.economie and p.calque_fenetres.get_child_count() < nfen + 1, "et s'active d'un clic")
	sons.economie = false
	if cte != null:
		var cal = cte._calendrier
		cal.regler(11, cte)
		_verifier(cal.actif == "noel" and int(cal.compte.get("noel", 0)) > 0 and cal.groupes["noel"].all(func(n): return n.visible), "décembre : sapin, Père Noël et guirlandes sur la place (%d éléments)" % int(cal.compte.get("noel", 0)))
		cal.regler(6, cte)
		_verifier(cal.actif == "quatorze" and cal.defile != null, "juillet : le défilé aérien du 14 Juillet")
		cal.regler(-1, cte)
		_verifier(cal.actif == "", "saisons coupées : plus d'événement")
		var cro = cte._croissance
		var t_av: int = jeu.world.t
		var debuts_av: Array = jeu.chantiers_debuts.duplicate()
		var emplois_av: bool = jeu.croissance_emplois
		jeu.croissance_emplois = true
		jeu.chantiers_debuts = [4, 8, 12, 15, 20]
		jeu.world.t = 22
		cro.avancer(0.1, 1.0)
		var familles := {}
		for st in cro.sites:
			familles[st["fam"]] = true
		_verifier(cro.sites.size() >= 30 and cro.compte("fini") >= 3 and cro.compte("chantier") >= 1 and not cte._tracteurs.exclus.is_empty() and familles.size() >= 3,
				"la ville grandit : %d îlots neufs et %d chantiers au T3 1955, %d prévus d'ici 1975 (%s)" % [cro.compte("fini"), cro.compte("chantier"), cro.sites.size(), ", ".join(familles.keys())])
		var decor_ok := true
		var etapes := 0
		for st in cro.sites:
			if st["etat"] == "chantier":
				decor_ok = decor_ok and (st["fam"] == "pavillons" or st["decor"].size() >= 6)
				for nd in st["noeuds"]:
					if nd is Sprite2D and nd.texture.resource_path.contains("/chantier/"):
						etapes += 1
		var tous_pavillons: bool = cro.sites.all(func(st): return st["etat"] != "chantier" or st["fam"] == "pavillons" or int(st["annee"]) >= 1952)    # un lotissement, et les immeubles de la Reconstruction, montent par le bas
		_verifier(decor_ok and (etapes > 0 or tous_pavillons), "les chantiers ont leur décor (grue, baraque, bétonnière…) et leurs étapes de construction (%d dessins)" % etapes)
		jeu.world.t = t_av
		jeu.chantiers_debuts = debuts_av
		cro.avancer(0.1, 1.0)
		var tau_av: float = float(jeu.world.t) + float(jeu.mois) / 3.0
		_verifier(cro.sites.all(func(st): return (st["etat"] == "") == (float(st["t0"]) > tau_av) and (st["etat"] != "fini") == (float(st["t0"]) + 4.0 > tau_av)),
				"une partie reprise plus tôt retrouve la ville d'alors (T%d %d : %d îlots neufs)" % [t_av % 4 + 1, 1950 + t_av / 4, cro.compte("fini")])
		# l'emploi fait pousser la ville : 160 places d'usine de plus, deux îlots de plus à lancer
		var besoin_av: float = jeu.croissance_besoin
		var cap_av: int = jeu.cap_vue
		var n_av: int = jeu.chantiers_debuts.size()
		jeu.croissance_besoin = 0.0
		jeu.cap_vue -= 160
		jeu._croissance_trimestre()
		_verifier(jeu.chantiers_debuts.size() - n_av >= 2, "160 places d'usine de plus : %d chantiers d'îlots lancés ce trimestre" % (jeu.chantiers_debuts.size() - n_av))
		jeu.chantiers_debuts = debuts_av
		jeu.croissance_besoin = besoin_av
		jeu.cap_vue = cap_av
		jeu.croissance_emplois = emplois_av
		var trn = cte._train
		var vus := {}
		for k in 3000:
			trn.avancer(0.1, 1.0)
			vus[trn.etat] = true
		_verifier(trn.vehicules.size() == 4 and vus.has("arrivee") and vus.has("a_quai") and vus.has("depart") and trn.passages >= 1, "le train entre en gare, s'arrête à quai et repart (%d départs en 5 minutes)" % trn.passages)

	print("TOUT BON" if echecs == 0 else "%d ÉCHEC(S)" % echecs)
	quit(echecs)
