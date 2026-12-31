# 0.18a2 (sous xvfb-run) : le choix du paysage à la fondation, chaque ville de rivière et de l'intérieur chargée dans le jeu, et ce
# qui remplace la mer : quais, péniches, champ de foire, cortèges dans une grande rue, hôtels autour du parc, textes.
extends "res://tests/test_interface_18a1.gd"


func _essai() -> void:
	D.charger()
	jeu = root.get_node("Jeu")
	var sons = root.get_node("Sons")
	sons.guide = false
	p = load("res://jeu/principal.tscn").instantiate()
	root.add_child(p)
	p.ville_vive = true
	await _attendre(20)

	print("Choisir son paysage")
	p._fonder()
	await _attendre(6)
	var boutons := func(cle: String) -> Button:
		return _avec_meta(p._ville_section, "paysage").filter(func(b): return b.get_meta("paysage") == cle)[0]
	_verifier(_avec_meta(p._ville_section, "paysage").size() == 4 and boutons.call("").button_pressed, "quatre choix, « Au hasard » au départ")
	for x in [["riviere", "rivière"], ["interieur", "Loin de la mer"], ["cote", "bord de la mer"]]:
		boutons.call(x[0]).pressed.emit()
		await _attendre(2)
		_verifier(D.paysage(p._ville_choisie) == x[0] and p._ville_choisie != "" and boutons.call(x[0]).button_pressed and String(x[1]) in _textes(p._ville_section), "%s : %s" % [x[0], jeu.nom_ville(p._ville_choisie)])
		var vues := {}
		for k in 12:
			_avec_meta(p._ville_section, "autre_ville")[0].pressed.emit()
			vues[D.paysage(p._ville_choisie)] = true
		_verifier(vues.keys() == [x[0]], "  « Tirer une autre ville » reste dans ce paysage")
		if x[0] == "riviere":
			await _photo("1_paysage")
	p._montrer_ville()
	boutons.call("riviere").pressed.emit()
	var voulue: String = p._ville_choisie
	p._fonder()
	await _attendre(3)
	_verifier(D.paysage(p._ville_choisie) == "riviere", "la partie suivante garde le paysage choisi (%s, puis %s)" % [voulue, p._ville_choisie])
	_verifier(p.calque_fenetres.get_child_count() > 0 and D.VILLES.keys().size() >= 41, "%d villes en tout" % D.VILLES.size())

	print("Toutes les villes sans mer")
	var usines := {}
	for cle in D.VILLES:
		if D.paysage(cle) == "cote":
			continue
		await _controler_ville(cle, usines)
		var v = carte.ville
		var fautes := []
		var persos := {}
		for sp in v.objets.get_children():
			if sp.has_meta("interlocuteur"):
				persos[sp.get_meta("interlocuteur")] = true
		if not persos.has("banquier") or v.case_banque.x < 0:
			fautes.append("banque")
		if v.equip_cases.size() < 10:
			fautes.append("%d équipements" % v.equip_cases.size())
		if v._face_au_parc.is_empty():
			fautes.append("pas d'hôtel au parc")
		for r in v.champ_de_foire:
			for c in v.urbain:
				if r.grow(-0.05).intersects(Rect2(Ville.bloc_u(c.x), Ville.bloc_v(c.y), 1.0, 1.0)):
					fautes.append("champ de foire sur les maisons")
		for q in v.QUARTIERS:
			var ici: Dictionary = v.parcelle_au_sol(v.centre_quartier(q))
			if ici.is_empty() or ici["quartier"] != q:
				var pt: Vector2 = Ville.plan(v.centre_quartier(q))        # une rue ou la place : au plus un îlot à côté
				var proche: bool = v.urbain.keys().any(func(c): return v.urbain[c]["quartier"] == q and Vector2(Ville.bloc_u(c.x) + 0.5, Ville.bloc_v(c.y) + 0.5).distance_to(pt) < 1.6)
				if not proche:
					fautes.append("le nom du quartier %s est ailleurs" % q)
		var pen = carte._large.peniches
		if D.paysage() == "riviere":
			if v.quais.size() < 2 or pen.bateaux.size() < 3 or pen.ponts.is_empty():
				fautes.append("quais %d, péniches %d, ponts %d" % [v.quais.size(), pen.bateaux.size(), pen.ponts.size()])
		elif not pen.bateaux.is_empty() or not v.quais.is_empty():
			fautes.append("une rivière à l'intérieur ?")
		sons._melanger()
		if sons._cible.get("mer", 0.0) > 0.0:
			fautes.append("on entend la mer")
		if v.rues_de_fete.size() < 2 or v.rues_de_fete[false][2] < 6 or v.rues_de_fete[true][2] < 6:
			fautes.append("pas de grande rue (%s)" % str(v.rues_de_fete))
		_verifier(fautes.is_empty(), "  banque, équipements, hôtels, champ de foire%s %s" % [", quais et péniches" if D.paysage() == "riviere" else "", str(fautes) if not fautes.is_empty() else ""])

	print("La vie d'une ville de rivière")
	await _fonder("riviere_02")
	var pn = carte._large.peniches
	var avant: Array = pn.bateaux.map(func(b): return b["u"])
	await _passer(4.0)
	var bouge: Array = []
	for k in avant.size():
		bouge.append(absf(pn.bateaux[k]["u"] - avant[k]) > 0.05)
	_verifier(bouge.count(true) == 2 and bouge.count(false) >= 1, "deux péniches avancent, les autres restent à quai")
	var chemin: PackedVector2Array = pn._pts
	_verifier(pn.bateaux.all(func(b): return absf(Ville.plan(b["sp"].position).y - carte.ville.sol._v_riviere(chemin, b["u"])) < 0.25), "elles restent sur l'eau")
	await _au(4, 1)
	await _passer(1.0)
	var bande = carte._calendrier.bande
	_verifier(bande != null and bande.get_child_count() > 10 and bande.v1 > bande.v0 + 5.0, "le carnaval passe dans une grande rue")
	await _au(49)
	await _passer(1.0)
	carte.voir_la_fete("foraine")
	await _passer(4.0)
	await _photo("2_foire")
	var une: Dictionary = Ev.texte("foraine")
	_verifier("champ de foire" in str(une) and not "bord de la mer" in str(une) and Ev.photo("foraine") != null, "L'Écho parle du champ de foire")
	await _au(72)
	await _passer(2.0)
	_verifier(carte.tour.genre == "flamme" and carte.tour.route.size() >= 6, "la flamme passe dans une grande rue (%d carrefours)" % carte.tour.route.size())
	await _photo("3_flamme")
	p.fermer_fenetres()
	p._evenement_en_ville("foraine")
	_verifier("champ de foire" in _textes(p.bandeau_ville), "le bandeau aussi")

	print("TOUT BON" if echecs == 0 else "%d ÉCHEC(S)" % echecs)
	quit(0 if echecs == 0 else 1)
