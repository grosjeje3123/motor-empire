# 0.18a3 (sous xvfb-run) : les crises à l'écran : essais d'endurance et risque, page de L'Écho d'un concurrent puis du joueur, la
# décision, l'agent qui change d'enseigne, la queue des voitures en panne, le scandale.
extends "res://tests/test_interface_18a1.gd"
const Cr = preload("res://moteur/crises.gd")


func _une_page(e: Dictionary) -> String:
	p.fermer_fenetres()
	p.evenement(e)
	await _attendre(3)
	var t := _textes(p.calque_fenetres)
	_verifier(not "{" in t, "  rien d'oublié dans la page « %s »" % e["cle"])
	return t


func _essai() -> void:
	D.charger()
	jeu = root.get_node("Jeu")
	root.get_node("Sons").guide = false
	p = load("res://jeu/principal.tscn").instantiate()
	root.add_child(p)
	p.ville_vive = true
	await _attendre(20)
	await _fonder("riviere_04")
	var w = jeu.world
	var moi = jeu.joueur
	var riv = w.companies.filter(func(c): return c.name == "Montclair")[0]

	print("Les essais d'endurance")
	await _au(44)
	moi.units_hist = [300, 300, 300, 300, 300, 300, 300, 300, 300, 300, 300, 300]
	moi.revenue_hist = [1.8e6, 1.8e6, 1.8e6, 1.8e6]
	moi.profit_hist = [4e5, 4e5, 4e5, 4e5]
	moi.recherche_hist = [1e4, 1e4, 1e4, 1e4]
	moi.cash = 5e6
	for c in w.companies:
		if c != moi:
			c.units_hist = [250, 250, 250, 250, 250, 250, 250, 250, 250, 250, 250, 250]
			c.cash = 3e6
			c.debt = 0.0
			c.profit_hist = [3e5, 3e5, 3e5, 3e5]
			c.recherche_hist = [2e5, 2e5, 2e5, 2e5]
	p.aller("recherche")
	await _attendre(4)
	var ec = p.ecrans["recherche"]
	var b := _avec_meta(ec, "essais")
	_verifier(b.size() == 3 and b[1].button_pressed, "trois niveaux, « Courants » au départ")
	var mot := func() -> String:
		var l := _avec_meta(ec, "risque")
		return "" if l.is_empty() else String(l[0].get_meta("risque"))
	var r0: String = mot.call()
	b[0].pressed.emit()
	await _attendre(3)
	var p0: float = Cr.risque(w, moi)[1]
	_avec_meta(ec, "essais")[2].pressed.emit()
	await _attendre(3)
	_verifier(moi.endurance == 2 and Cr.risque(w, moi)[1] < p0, "poussés : risque %d %% au lieu de %d (au départ : %s, maintenant : %s)" % [100 * Cr.risque(w, moi)[1], 100 * p0, r0, mot.call()])
	await _photo("1_essais")
	moi.endurance = 0
	var Att = load("res://jeu/attention.gd")
	_verifier(Cr.risque(w, moi)[0] != "élevé" or Att.liste(jeu, true).any(func(x): return String(x["cle"]).begins_with("vice")), "un risque élevé est dit dans « À votre attention » (%s)" % Cr.risque(w, moi)[0])

	print("Un concurrent frappé")
	await _au(50)
	riv.crises = [{"type": "vice", "t": 50, "modele": riv.active_models()[0].name, "corps": riv.active_models()[0].spec.body}]
	jeu.change.emit()
	await _attendre(4)
	var e: Dictionary = Ev.trouver(w, "vice")
	var t: String = await _une_page(e)
	_verifier("Montclair" in t and riv.active_models()[0].name in t and "les garages" in t.to_lower(), "L'Écho nomme la maison et la voiture")
	await _photo("2_une_rivale")
	p.fermer_fenetres()
	_verifier(Cf.du_moment(w, moi).is_empty(), "rien à décider pour le joueur")
	var queue: Array = carte.ville.objets.get_children().filter(func(s): return s.has_meta("panne") and not s.is_queued_for_deletion())
	_verifier(queue.size() == 7 * riv.lots.size(), "%d voitures en panne devant ses %d concessions" % [queue.size(), riv.lots.size()])
	await _passer(3.0)
	carte.viser(queue[1].position, 1.6)
	await _passer(2.0)
	await _photo("3_queue")
	await _au(54)
	jeu.change.emit()
	await _attendre(3)
	_verifier(carte.ville.objets.get_children().filter(func(s): return s.has_meta("panne") and not s.is_queued_for_deletion()).is_empty(), "un an après, la queue a disparu")

	print("Le joueur frappé")
	riv.crises = []
	await _au(56)
	moi.crises = [{"type": "vice", "t": 56, "modele": moi.active_models()[0].name, "corps": moi.active_models()[0].spec.body}]
	jeu.change.emit()
	await _attendre(3)
	_verifier(Cf.du_moment(w, moi).get("cle", "") == "vice", "la décision est à prendre")
	p.fermer_fenetres()
	p.carrefour()
	await _attendre(4)
	t = _textes(p.calque_fenetres)
	_verifier("Rappeler" in t and "Nier" in t and "silence" in t and "en panne" in t and not "{" in t and "de vos moyens" in t, "la page et les trois conduites, avec votre effort de recherche")
	await _photo("4_decision")
	var nd: int = moi.dealers.size()
	var bn: Array = _avec_meta(p.calque_fenetres, "carrefour").filter(func(x): return x.get_meta("carrefour") == "nier")
	bn[0].pressed.emit()
	await _attendre(4)
	_verifier(moi.carrefours.get("vice", "") == "nier" and moi.dealers.size() == nd - 1, "nier : un agent est parti (%d concessions sur %d)" % [moi.dealers.size(), nd])
	_verifier(p.calque_fenetres.get_child_count() == 0 and Cf.du_moment(w, moi).is_empty(), "la décision est close")
	moi.crises[0]["su"] = 58
	moi.crises[0]["agent"] = "centre"
	moi.crises[0]["vers"] = "Adler"
	t = await _une_page(Ev.trouver(w, "vice_su"))
	_verifier("Votre note interne" in t and "passe chez Adler" in t, "la fuite, au nom du joueur")

	print("Le scandale")
	riv.crises = [{"type": "scandale", "t": 56}]
	t = await _une_page(Ev.trouver(w, "scandale"))
	_verifier("Le patron de Montclair s'en va" in t and Ev.photo("scandale") != null, "la page du scandale, avec sa photo")
	await _photo("5_scandale")
	p.fermer_fenetres()

	print("La vie continue")
	jeu.world.t = 57
	for k in 2:
		jeu.trimestre_suivant()
		await _attendre(3)
	_verifier(jeu.world.t == 59 and moi.recherche_hist.size() == 6, "deux trimestres joués, la recherche notée")
	print("TOUT BON" if echecs == 0 else "%d ÉCHEC(S)" % echecs)
	quit(0 if echecs == 0 else 1)
