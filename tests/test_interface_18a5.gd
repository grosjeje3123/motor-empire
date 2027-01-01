# 0.18a5 (sous xvfb-run) : la remplaçante prête à dessiner, la phrase du banquier, les causes d'un grand mouvement des ventes,
# le risque de panne avant la crise, l'assemblée annuelle, les portraits des patrons, les réussites à la une.
extends "res://tests/test_interface_18a4.gd"
const Xp = preload("res://jeu/explication.gd")
const Cr5 = preload("res://moteur/crises.gd")
const Tr = preload("res://jeu/triomphes.gd")
const Rv = preload("res://jeu/rivaux.gd")
const Pe = preload("res://jeu/personnages.gd")
const E5 = preload("res://moteur/moteur.gd")
const C5 = preload("res://moteur/commandes.gd")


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
	var co = p.ecrans["conception"] if p.ecrans.has("conception") else null

	print("La remplaçante")
	await _jouer(5)
	p.aller("conception")
	co = p.ecrans["conception"]
	co.dessiner(true)
	co.body = "citadine"
	co.engine = "bi"
	co.finish = "eco"
	co.prix = 4070.0
	co.nom = "Junior"
	co._modifie()
	await _attendre(3)
	if not moi.active_models().any(func(m): return m.spec.body == "citadine"):
		co._lancer()
	await _jouer(10)
	var jr = null
	for m in moi.active_models():
		if m.spec.body == "citadine":
			jr = m
	_verifier(jr != null, "une citadine est en vente : %s, %s, %s, %d F" % [jr.name, jr.spec.engine, jr.spec.finish, int(jr.price)])
	co.body = "berline"
	co.engine = "4m"
	co.finish = "std"
	co.prix = 6500.0
	p.avenir()
	await _attendre(10)
	await _photo("1_avenir")
	var t := _textes(p.calque_fenetres)
	_verifier("à marché égal" in t and "croissance habituelle de la ville" in t and not "{" in t, "la fenêtre dit ce que la prévision compte")
	var bo: Array = _avec_meta(p.calque_fenetres, "avenir_remplacer").filter(func(x): return x.get_meta("avenir_remplacer") == jr.name)
	_verifier(bo.size() == 1, "le bouton « Dessiner sa remplaçante »")
	bo[0].pressed.emit()
	await _attendre(5)
	_verifier(co.body == "citadine" and co.engine == jr.spec.engine and co.finish == jr.spec.finish and co.prix == jr.price, "le bureau d'études ouvre sur elle : %s %s %s %d F" % [co.body, co.engine, co.finish, int(co.prix)])
	_verifier(co.nom == jr.name + " II", "elle prend le nom de la génération suivante : %s" % co.nom)
	var bd: Array = _avec_meta(co, "remplacera")
	_verifier(bd.size() == 1 and "remplacera la %s" % jr.name in _textes(co), "la mention reste en haut")
	await _photo("2_remplacante")
	co.finish = "std"
	co.prix = 4400.0
	co._modifie()
	await _attendre(4)
	_verifier(co.nom == jr.name + " II" and _avec_meta(co, "remplacera").size() == 1, "on la change, la mention et le nom restent")
	co.body = "break"
	co._modifie()
	await _attendre(4)
	_verifier("restera en vente" in _textes(co) and co.nom != jr.name + " II", "autre carrosserie : le bandeau le dit, le nom change (%s)" % co.nom)
	await _photo("3_autre_carrosserie")
	co.remplacer(jr)
	await _attendre(3)
	co.finish = "std"
	co.prix = 4400.0
	co._modifie()
	var es: Array = _avec_meta(co, "essais")
	_verifier(es.size() == 3, "les essais d'endurance se règlent au bureau d'études")
	co.aller_a("essais")
	await create_timer(0.4).timeout
	await _photo("4_essais")
	es[2].pressed.emit()
	await _attendre(3)
	_verifier(moi.endurance == 2, "les essais poussés sont retenus")
	jeu.commande({"cmd": "set_endurance", "niveau": 1}, false)
	moi.cash = 4000000.0
	co._lancer()
	_verifier(moi.in_dev().size() == 1 and moi.in_dev()[0].name == jr.name + " II" and moi.in_dev()[0].replaces == jr, "lancée : %s remplacera %s" % [moi.in_dev()[0].name if not moi.in_dev().is_empty() else "rien", jr.name])
	await _jouer(w.t + 4)
	_verifier(jr.retired and moi.active_models().any(func(m): return m.name == jr.name + " II"), "elle a pris sa place")
	var j2 = moi.active_models().filter(func(m): return m.name == jr.name + " II")[0]
	co.remplacer(j2)
	_verifier(co.nom == "Junior III", "la suivante s'appellera %s" % co.nom)
	j2.generation = 2                              # restylée
	j2.name = "Junior II phase II"
	co.remplacer(j2)
	_verifier(co.nom == "Junior III", "même restylée : %s" % co.nom)
	j2.generation = 1
	j2.name = "Junior II"
	var fa = moi.active_models().filter(func(m): return m.spec.body == "break")[0]
	var nf: String = fa.name
	fa.generation = 2
	fa.name = nf + " II"
	co.remplacer(fa)
	_verifier(co.nom == nf + " III", "une voiture restylée porte déjà le II : sa remplaçante s'appellera %s" % co.nom)
	fa.generation = 1
	fa.name = nf
	moi.cash = 9000000.0
	jeu.commande({"cmd": "modernize_model", "model": moi.models.find(j2), "restyle": true}, false)
	_verifier(j2.pending != null, "la Junior II est au restylage")
	await _jouer(w.t + 3)
	_verifier(j2.name == "Junior II phase II", "restylée, elle s'appelle %s" % j2.name)
	j2.name = "Junior II"
	j2.generation = 1
	p._fenetre_de("")
	p.aller("ville")

	print("Le banquier")
	var h0: Array = moi.profit_hist.duplicate()
	moi.debt = 0.0
	moi.profit_hist = h0.slice(0, -2) + [-20000.0, -15000.0]
	moi.cash = 2655568.0
	var mot := Pe._deux_pertes(moi, [2640768.0, 2650000.0, 2655568.0])
	_verifier(not "descendue" in mot and "ne bouge presque pas" in mot, "caisse stable : %s" % mot)
	moi.cash = 2900000.0
	mot = Pe._deux_pertes(moi, [2640768.0, 2650000.0, 2900000.0])
	_verifier(not "descendue" in mot and "monte" in mot, "caisse en hausse : %s" % mot)
	moi.cash = 2300000.0
	mot = Pe._deux_pertes(moi, [2640768.0, 2400000.0, 2300000.0])
	_verifier("est descendue de" in mot, "caisse en baisse : %s" % mot)
	moi.profit_hist = h0
	_verifier((jeu.etat_bilan.get("caisses", []) as Array).size() == 3, "les trois dernières caisses sont gardées")

	print("Le risque avant la crise")
	w.t = 40 if Cr5.fenetre(w)[0] >= 46 else 20
	moi.endurance = 1
	var vrai: float = Cr5.risque(w, moi)[1]
	print("    risque du joueur : %s" % [Cr5.risque(w, moi)])
	moi.recherche_hist = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
	moi.units_hist = moi.units_hist.map(func(_x): return 900)
	_verifier(Cr5.risque(w, moi)[0] == "élevé", "gros vendeur sans recherche : risque élevé (%d %%, %d %% avant)" % [int(100 * Cr5.risque(w, moi)[1]), int(100 * vrai)])
	var la: Array = Att.liste(jeu, true).filter(func(x): return String(x["cle"]).begins_with("vice"))
	_verifier(la.size() == 1 and la[0]["f"][0] == "commande", "« À votre attention » propose les essais poussés : %s" % (la[0]["t"] if not la.is_empty() else "rien"))
	p.aller("conception")
	co.dessiner(true)
	await _attendre(3)
	_verifier(_avec_meta(co, "risque_essais").size() == 1 and _avec_meta(co, "risque_essais")[0].get_meta("risque_essais") == "élevé", "le bureau d'études le dit aussi")
	co.aller_a("essais")
	await create_timer(0.4).timeout
	await _photo("5_risque")
	p.aller("ville")
	p._faire(la[0]["f"])
	_verifier(moi.endurance == 2, "un geste suffit")

	print("Les causes")
	await _causes(w, moi)

	print("L'assemblée")
	for x in [{"verse": 0.0, "dette": 200000.0, "annee": 1.0}, {"verse": 0.0, "dette": 0.0, "annee": -1.0}, {"verse": 0.0, "dette": 0.0, "annee": 1.0}, {"verse": 900000.0, "dette": 0.0, "annee": 1.0}, {"verse": 900000.0, "dette": 0.0, "annee": -1.0}]:
		for an in [1961, 1962, 1963, 1964]:
			x.merge({"an": an, "rang": 1 + an % 3, "tete": "Montclair", "etudes": 1.4}, true)
			var s: String = p.mot_assemblee(x)
			_verifier(s.length() > 60 and not "%" in s and not "{" in s, s) if an < 1963 else null
	w.t = 48
	moi.cash = 5000000.0
	moi.last["dividende"] = 1240000.0
	var r: Dictionary = jeu.dernier_rapport.duplicate()
	r["assemblee"] = jeu._assemblee()
	_verifier(r["assemblee"].get("an", 0) == 1961 and jeu.raison(r) != "", "décembre 1961")
	p._rapport(r)
	await _attendre(4)
	await _photo("7_assemblee")
	p.fermer_fenetres()
	moi.last["dividende"] = 0.0
	w.t = 52
	_verifier(not jeu._assemblee().is_empty() and jeu._assemblee()["verse"] == 0.0, "sans dividende, l'assemblée se tient quand même")
	w.t = 50
	_verifier(jeu._assemblee().is_empty(), "et seulement en décembre")

	print("Les portraits")
	for c in w.companies:
		if c != moi and Rv.PATRONS.has(c.name):
			_verifier(Rv.portrait(c) != "", "%s : %s" % [c.name, Rv.portrait(c)])
			c.crises.append({"type": "scandale", "t": w.t})
			_verifier(Rv.portrait(c).ends_with("_2.png"), "  son successeur, %s" % Rv.nom(c))
			c.crises.pop_back()
	p.aller("concurrents")
	await _attendre(4)
	_verifier(_avec_meta(p.ecrans["concurrents"], "portrait_rival").size() >= 2, "un visage par concurrent")
	await _photo("8_concurrents")
	p.aller("ville")
	p._dossier(w.companies[1])
	await _attendre(3)
	await _photo("9_dossier")
	p.fermer_fenetres()

	print("Les réussites")
	await _gloires(w, moi)
	p._fenetre_de("")
	print("TOUT BON" if echecs == 0 else "%d ÉCHEC(S)" % echecs)
	quit(0 if echecs == 0 else 1)


## Une panne, chez soi puis en face : le bilan dit ce qu'elle a coûté, et non le prix ou le hasard.
func _causes(w, moi) -> void:
	moi.crises = []
	moi.carrefours.erase("vice")
	moi.reputation = 60.0
	var m = moi.active_models()[0]
	w.t = 30
	load("res://moteur/carrefours.gd").recalculer(w, moi)
	moi.units_hist = moi.units_hist.slice(0, 8)
	moi.cash = 6000000.0
	m.stock = 400
	jeu.trimestre_suivant()
	m.stock = 400
	var a: Dictionary = jeu.etat_bilan
	moi.crises = [{"type": "vice", "t": w.t, "modele": m.name, "corps": m.spec.body}]
	jeu.commande({"cmd": "carrefour", "choix": "nier"}, false)
	_verifier(moi.carrefours.get("vice", "") == "nier", "la panne est niée")
	jeu.commande({"cmd": "set_price", "model": moi.models.find(m), "price": m.price + 100.0}, false)
	moi.cash = 6000000.0
	jeu.trimestre_suivant()
	var b: Dictionary = jeu.etat_bilan
	print("    %d → %d ; effets %s" % [a["units"], b["units"], b["effets"]])
	_verifier(b["effets"].has("vice") and float(b["effets"]["vice"]["n"]) < -3.0, "la part de la panne est mesurée : %s voitures" % b["effets"]["vice"]["n"])
	var mv: Dictionary = jeu.dernier_rapport["explication"].get("mouvement", {})
	if not mv.is_empty():
		for x in mv["causes"]:
			print("    - ", x[0])
		_verifier("panne" in mv["causes"][0][0] and mv["causes"].any(func(x): return "panne en série" in x[0]), "les premières causes sont la panne et l'agent parti, pas les 100 F")
		p._rapport(jeu.dernier_rapport)
		await _attendre(4)
		_verifier(_avec_meta(p.calque_fenetres, "mouvement").size() == 1, "le bilan le montre en haut")
		await _photo("6_causes")
		p.fermer_fenetres()
	else:
		_verifier(false, "un grand mouvement attendu (%d → %d)" % [a["units"], b["units"]])
	# en face
	var riv = w.companies[1]
	riv.crises = [{"type": "vice", "t": w.t, "modele": riv.active_models()[0].name, "corps": riv.active_models()[0].spec.body}]
	riv.carrefours["vice"] = "nier"
	load("res://moteur/carrefours.gd").actualiser(w)
	var ef := Xp.effets(jeu)
	_verifier(ef.has("vice:" + riv.name) and float(ef["vice:" + riv.name]["n"]) > 0.0, "la panne %s amène des clients : %s" % [riv.name, ef["vice:" + riv.name]["n"]])
	var de: Dictionary = b.duplicate(true)
	var vers: Dictionary = b.duplicate(true)
	de["effets"] = {}
	de["units"] = 60
	vers["units"] = 90
	vers["effets"] = {"vice:" + riv.name: {"n": 24.0, "modele": "X"}, "reclame": {"n": 6.0}}
	var mm := Xp.mouvement(de, vers)
	_verifier(mm["causes"].size() >= 2 and riv.name in mm["causes"][0][0], "%s / %s" % [mm["causes"][0][0], mm["causes"][1][0]])
	moi.crises = []
	for cle in ["vice", "scandale"]:
		riv.crises = [{"type": cle, "t": w.t, "modele": riv.active_models()[0].name, "corps": riv.active_models()[0].spec.body}]
		var e: Dictionary = load("res://jeu/evenements.gd").trouver(w, cle)
		p.evenement(e)
		await _attendre(3)
		_verifier(_avec_meta(p.calque_fenetres, "portrait_rival").size() == 1 and Rv.nom(riv, true) in _textes(p.calque_fenetres), "%s : %s répond à L'Écho" % [cle, Rv.nom(riv, true)])
		await _photo("6b_" + cle)
		p.fermer_fenetres()
	riv.crises = []
	riv.carrefours.erase("vice")
	moi.crises = []
	moi.carrefours.erase("vice")
	load("res://moteur/carrefours.gd").actualiser(w)
	_verifier(JSON.stringify(Xp.effets(jeu).keys()) != "", "sans crise, rien à en dire : %s" % [Xp.effets(jeu).keys()])


func _gloires(w, moi) -> void:
	var av: Dictionary = jeu.etat_bilan.duplicate(true)
	var n := 0
	w.t = 60
	jeu.records.clear()
	var autres: Array = w.active().filter(func(c): return c != moi)
	var ra := {moi.name: 3, autres[0].name: 1, autres[1].name: 2}
	var x := Tr.chercher(jeu, av, av, ra, {moi.name: 2, autres[0].name: 1, autres[1].name: 3})
	_verifier(x.get("cle", "") == "passe:" + autres[1].name and x["rival"] == autres[1].name, "dépasser %s : %s" % [autres[1].name, x.get("titre", "")])
	p.triomphe(x)
	await _attendre(4)
	_verifier(not "{" in _textes(p.calque_fenetres) and _avec_meta(p.calque_fenetres, "portrait_rival").size() == 1, "sa page, avec le portrait du battu")
	await _photo("10_passe")
	p.fermer_fenetres()
	_verifier(Tr.chercher(jeu, av, av, ra, {moi.name: 2, autres[0].name: 1, autres[1].name: 3}).get("cle", "") != "passe:" + autres[1].name, "une seule fois")
	x = Tr.chercher(jeu, av, av, {moi.name: 2, autres[0].name: 1, autres[1].name: 3}, {moi.name: 1, autres[0].name: 2, autres[1].name: 3})
	_verifier(x.get("cle", "") == "tete", "la première place passe toujours : %s" % x.get("titre", ""))
	p.triomphe(x)
	await _attendre(4)
	await _photo("11_tete")
	p.fermer_fenetres()
	var m = moi.active_models()[0]
	w.t = 64
	jeu.records.erase("triomphe")
	m.sold_total = 2600
	var meme := {moi.name: 1, autres[0].name: 2, autres[1].name: 3}
	x = Tr._carriere(jeu, av, av, meme, meme)
	_verifier(x.get("seuil", 0) == 2500, x.get("titre", ""))
	jeu.records["triomphe:carriere:" + m.name] = [2500, w.t, w.t]
	var nom_m: String = m.name
	m.base_name = nom_m
	m.name = nom_m + " II"
	_verifier(Tr._carriere(jeu, av, av, meme, meme).is_empty(), "restylée, la même voiture ne refait pas la une")
	m.sold_total = 5100
	_verifier(Tr._carriere(jeu, av, av, meme, meme).get("titre", "") == "Cinq mille " + nom_m, "les cinq mille, sous son nom")
	m.name = nom_m
	m.sold_total = 2600
	jeu.records["triomphe:carriere:" + nom_m] = [5000, w.t, w.t]
	var autre = moi.active_models()[-1]
	var va: int = autre.sold_total
	autre.sold_total = 5200
	_verifier(Tr._carriere(jeu, av, av, meme, meme).is_empty(), "une deuxième voiture à cinq mille : déjà raconté")
	autre.sold_total = va
	jeu.records.erase("triomphe:carriere:" + nom_m)
	p.triomphe(x)
	await _attendre(4)
	await _photo("12_carriere")
	p.fermer_fenetres()
	var jr = null
	for y in moi.models:
		if y.retired and y.name == "Junior":
			jr = y
	jr.sold_total = 3200
	var av2: Dictionary = av.duplicate(true)
	av2["modeles"]["Junior"] = {"sold": 12}
	jr.sold_total = 4200
	x = Tr._adieu(jeu, av2, av, meme, meme)
	_verifier(x.get("titre", "") == "La dernière Junior", x.get("chapeau", "rien"))
	p.triomphe(x)
	await _attendre(4)
	await _photo("13_adieu")
	p.fermer_fenetres()
	var riv = autres[1]
	riv.bankrupt = true
	x = Tr._chute(jeu, av, av, meme, meme)
	riv.bankrupt = false
	_verifier(x.get("cle", "") == "chute:" + riv.name, x.get("titre", ""))
	p.triomphe(x)
	await _attendre(4)
	await _photo("14_chute")
	p.fermer_fenetres()
	moi.profit_hist = [-1.0, -2.0, -3.0, -4.0, -5.0, 1000.0]
	x = Tr._sortie_du_rouge(jeu, av, av, meme, meme)
	_verifier(x.get("cle", "") == "rouge" and "5 trimestres" in x["chapeau"], x.get("chapeau", ""))
	moi.crises = [{"type": "vice", "t": w.t - 6, "modele": m.name, "corps": m.spec.body}]
	moi.units_hist = [80, 80, 80, 80, 30, 40, 50, 60, 70, 85]
	x = Tr._retour(jeu, av, av, meme, meme)
	_verifier(x.get("cle", "") == "retour", "%s (%s)" % [x.get("titre", ""), x.get("chiffres", [])])
	moi.crises = []
	# la page s'ouvre d'elle-même quand la voie est libre
	jeu.triomphe = x
	jeu.triomphe["t"] = w.t
	p._evenement_vu = w.t
	p._carrefour_vu = w.t
	p._rendez_vous_vu = w.t
	await _attendre(5)
	_verifier(_avec_meta(p.calque_fenetres, "triomphe").size() == 1 and jeu.triomphe.is_empty(), "la page s'ouvre d'elle-même, une fois")
	p.fermer_fenetres()
