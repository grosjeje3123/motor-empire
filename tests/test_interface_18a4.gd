# 0.18a4 (sous xvfb-run) : le concours du Salon, le conseil de 1959 et l'avenir de la gamme, l'assemblée des actionnaires, les
# patrons concurrents, les noms de la carte qui évitent les concessions, la livrée de rechange de Bellandi.
extends "res://tests/test_interface_18a1.gd"
const Sl = preload("res://moteur/salon.gd")
const Dc = preload("res://moteur/declin.gd")
const Att = preload("res://jeu/attention.gd")


func _jouer(t: int) -> void:
	while jeu.world.t < t and not jeu.finie():
		jeu.joueur.cash = maxf(jeu.joueur.cash, 1500000.0)
		p.fermer_fenetres()
		for cf in [load("res://moteur/carrefours.gd").du_moment(jeu.world, jeu.joueur)]:
			if not cf.is_empty():
				jeu.commande({"cmd": "carrefour", "choix": cf["defaut"]})
		jeu.trimestre_suivant()
		if jeu.world.t % 4 == 0:
			await _attendre(1)
	p.fermer_fenetres()
	p.vitesse = 0


func _essai() -> void:
	D.charger()
	jeu = root.get_node("Jeu")
	root.get_node("Sons").guide = false
	p = load("res://jeu/principal.tscn").instantiate()
	root.add_child(p)
	p.ville_vive = true
	await _attendre(20)
	jeu.teinte = "rouge"
	await _fonder("cote_02")
	jeu.teinte = "rouge"
	var w = jeu.world
	var moi = jeu.joueur
	moi.cash = 4000000.0

	print("Le Salon")
	await _jouer(7)
	_verifier(Sl.ouvert(w) and not jeu.a_un_stand(), "octobre 1951 : le Salon ouvre, sans stand")
	var li: Array = Att.liste(jeu, true).filter(func(x): return String(x["cle"]).begins_with("salon"))
	_verifier(li.size() == 1 and "votera" in li[0]["t"], "la colonne de gauche le dit")
	p.salon()
	await _attendre(4)
	var b: Array = _avec_meta(p.calque_fenetres, "salon_stand")
	_verifier(b.size() == 1 and not b[0].disabled, "un stand à prendre : %s" % b[0].text)
	await _photo("1_salon_sans_stand")
	b[0].pressed.emit()
	await _attendre(4)
	b = _avec_meta(p.calque_fenetres, "salon_vedette")
	_verifier(jeu.a_un_stand() and b.size() >= 1, "le stand est pris, %d voiture(s) à présenter" % b.size())
	await _photo("2_salon_choix")
	b[0].pressed.emit()
	await _attendre(4)
	var t := _textes(p.calque_fenetres)
	_verifier("palmarès" in t and "Prix du public" in t and "Prix de la technique" in t and not "{" in t, "le palmarès tombe aussitôt")
	var vu := 0
	for x in w.salon["votes"]:
		for c in w.active():
			if c.name == x["qui"] and p.exposes(c)[0][0].name == x["modele"]:
				vu += 1
	_verifier(vu == w.salon["votes"].size(), "chaque stand montre la voiture pour laquelle on a voté")
	await _photo("3_salon_palmares")
	p.fermer_fenetres()
	jeu.trimestre_suivant()
	p._rapport(jeu.dernier_rapport)
	await _attendre(3)
	_verifier(_avec_meta(p.calque_fenetres, "palmares").size() == 1 and jeu.raison(jeu.dernier_rapport) != "", "le bilan de décembre le rappelle (%s)" % jeu.raison(jeu.dernier_rapport))

	print("Le conseil de 1959")
	jeu.commande({"cmd": "dealer_open", "district": "centre"})
	await _jouer(36)
	p._evenement_vu = w.t
	p._rendez_vous_vu = -1
	await _attendre(6)
	t = _textes(p.calque_fenetres)
	_verifier("Conseil de direction" in t and "années 60" in t and "Sommes-nous prêts" in t and not "{" in t, "il s'ouvre de lui-même")
	_verifier(_avec_meta(p.calque_fenetres, "avenir").size() == moi.active_models().size(), "une ligne par voiture")
	await _photo("4_conseil")
	p.fermer_fenetres()
	await _attendre(4)
	_verifier(p.calque_fenetres.get_child_count() == 0, "une seule fois")
	var me: Dictionary = Dc.menacee(w, moi)
	_verifier(not me.is_empty() and Att.liste(jeu, true).any(func(x): return x["f"] == ["avenir"]), "la voiture menacée est dans « À votre attention » : %s" % (me["m"].name if not me.is_empty() else "aucune"))
	p._faire(["avenir"])
	await _attendre(16)
	var br: Array = _avec_meta(p.calque_fenetres, "avenir_restyle")
	_verifier(br.size() == (1 if not Dc.modernisation(w, moi, moi.active_models()[0]).is_empty() else 0) and _avec_meta(p.calque_fenetres, "avenir_remplacer").size() >= 1, "les gestes possibles : remplacer, et %s" % (br[0].text.replace("\n", " ") if not br.is_empty() else "pas de modernisation qui se rembourse"))
	if not br.is_empty():
		br[0].pressed.emit()
		await _attendre(4)
		_verifier("Moderniser la" in _textes(p.calque_fenetres), "le bouton ouvre la modernisation de cette voiture")
	var part_avant: float = D.RESTYLE_SHARE
	D.RESTYLE_SHARE = 0.01                         # des travaux pour presque rien : la proposition doit venir
	p.avenir()
	await _attendre(20)
	br = _avec_meta(p.calque_fenetres, "avenir_restyle")
	_verifier(br.size() == 1, "une modernisation rentable est proposée : %s" % (br[0].text.replace("\n", " ") if not br.is_empty() else "non"))
	await _photo("4b_avenir")
	if not br.is_empty():
		br[0].pressed.emit()
		await _attendre(4)
		_verifier("Moderniser la" in _textes(p.calque_fenetres), "le bouton ouvre la modernisation, déjà réglée")
	D.RESTYLE_SHARE = part_avant
	p.fermer_fenetres()
	p.aller("catalogue")
	await _attendre(4)
	_verifier(_avec_meta(p.ecrans["catalogue"], "declin").size() >= 1 and _avec_meta(p.ecrans["catalogue"], "avenir").size() == 1, "le catalogue dit ce qu'elle vendra dans deux ans")
	await _photo("5_catalogue")
	p._fenetre_de("")

	print("Une voiture qui dure")
	moi.cash = 6000000.0
	p._fenetre_de("")
	p.aller("conception")
	var co = p.ecrans["conception"]
	co.dessiner(true)
	co.body = "citadine"
	co.engine = "bi"
	co.finish = "eco"
	co.prix = 4200.0
	co._modifie()
	await _attendre(5)
	_verifier(_avec_meta(co, "duree").size() == 1 and "trois ans" in _textes(co), "l'étude dit ce que la voiture vendra dans trois ans")
	_verifier("moyenne sur 3 ans" in _textes(co), "la marge en plus est celle des trois ans")
	await create_timer(0.6).timeout
	await _attendre(3)
	await _photo("5b_conception")
	var pd: Array = _avec_meta(co, "plus_durable")
	if not pd.is_empty():
		print("    ", pd[0].text)
		pd[0].pressed.emit()
		await _attendre(5)
		_verifier(co.finish != "eco" or co.engine != "bi", "le bouton applique le choix qui dure (%s, %s)" % [co.finish, co.engine])
	var lc: Array = Att.liste(jeu, true).filter(func(x): return x["f"] == ["projet"])
	print("    carrosserie de plus : ", lc[0]["t"] if not lc.is_empty() else "rien à proposer")
	if not lc.is_empty():
		p._faire(["projet"])
		await _attendre(4)
		_verifier(co.body == String(lc[0]["cle"]).split(":")[1], "« Ouvrir ce projet » prépare cette voiture-là")
	p._fenetre_de("")

	print("L'assemblée")
	await _jouer(45)
	moi.cash = 8000000.0
	moi.debt = 0.0
	var la: Array = Att.liste(jeu, true).filter(func(x): return String(x["cle"]).begins_with("assemblee"))
	_verifier(la.size() == 1 and "décembre" in la[0]["t"], "prévenu dès le printemps : %s" % (la[0]["t"] if la.size() == 1 else "rien"))
	p.aller("finances")
	await _attendre(4)
	p.fermer_fenetres()
	await _attendre(3)
	_verifier(_avec_meta(p.ecrans["finances"], "assemblee").size() >= 1 and "décembre 1961" in _textes(p.ecrans["finances"]), "Finances annonce la prochaine assemblée")
	await _photo("6_finances")
	await _jouer(47)
	moi.cash = 8000000.0
	moi.debt = 0.0
	jeu.trimestre_suivant()
	_verifier(jeu.raison(jeu.dernier_rapport) != "" and not jeu.dernier_rapport["assemblee"].is_empty(), "décembre 1961 arrête le temps (%s)" % jeu.raison(jeu.dernier_rapport))
	p.fermer_fenetres()
	jeu.dernier_rapport["rival_dit"] = {"qui": "Bellandi", "patron": "Aldo Bellandi", "sujet": "pertes", "texte": "On me dit que Minerva compte ses sous. Moi, je compte mes clients."}
	p._rapport(jeu.dernier_rapport)
	await _attendre(4)
	t = _textes(p.calque_fenetres)
	_verifier(_avec_meta(p.calque_fenetres, "assemblee").size() == 1 and "Versé aux actionnaires" in t and "Il reste en caisse" in t, "le bilan pose le compte")
	_verifier(_avec_meta(p.calque_fenetres, "rival_dit").size() == 1 and "Aldo Bellandi" in t, "un patron concurrent y parle")
	await _photo("7_bilan")
	p.fermer_fenetres()

	print("La carte à quatre constructeurs")
	p._fenetre_de("")
	p.aller("ville")
	await _jouer(56)
	_verifier(jeu.couleur(w.companies.filter(func(c): return c.name == "Bellandi")[0]) == Color("d8a81e"), "devant un joueur vermillon, Bellandi roule en jaune")
	p.fermer_fenetres()
	await _passer(1.0)
	carte.calque.queue_redraw()
	await _attendre(4)
	var caches := 0.0
	var pire := ""
	var ca = carte.calque
	for n in ca.cadres:
		for g in ca.genes:
			if String(n).begins_with("USINE ") and String(g).begins_with("usine"):
				var c = jeu.entreprise_usine(g)
				if c != null and String(n) == "USINE " + c.name.to_upper():
					continue
			var part: float = ca.cadres[n].intersection(ca.genes[g]).get_area() / maxf(1.0, ca.genes[g].get_area())
			if part > caches:
				caches = part
				pire = "%s sur %s" % [n, g]
	_verifier(ca.cadres.size() >= 8 and caches < 0.25, "%d noms ; celui qui cache le plus un terrain d'autrui en couvre %d %% (%s)" % [ca.cadres.size(), int(100 * caches), pire])
	var croises := 0
	var l: Array = ca.cadres.values()
	for i in l.size():
		for k in range(i + 1, l.size()):
			croises += 1 if l[i].intersects(l[k]) else 0
	_verifier(croises == 0, "aucun nom sur un autre")
	await _photo("8_carte")
	print("TOUT BON" if echecs == 0 else "%d ÉCHEC(S)" % echecs)
	quit(0 if echecs == 0 else 1)
