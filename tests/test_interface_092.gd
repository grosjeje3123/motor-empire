# Concessions une par une dans l'interface (0.9a2), avec affichage (sous xvfb-run sans écran) : hall et remise dans la
# fenêtre Concessions et sur la fiche de la ville, fenêtre « Gérer la concession » (bilan, hall, agrandissement,
# remise chiffrés avant décision), reprise d'une partie. Code de sortie : nombre d'échecs.
extends SceneTree

const D = preload("res://moteur/D.gd")
const E = preload("res://moteur/moteur.gd")
const R = preload("res://moteur/reseau.gd")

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


func _essai() -> void:
	p = load("res://jeu/principal.tscn").instantiate()
	root.add_child(p)
	p.ville_vive = true
	jeu = root.get_node("Jeu")
	root.get_node("Sons").guide = false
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
	_verifier(jeu.world.regles == jeu.REGLES and jeu.world.reseau_actif() and c.halls.size() == 2, "une nouvelle partie a ses halls : un par concession")
	c.cash += 4000000.0
	for etude in [{"cmd": "design_model", "name": "Puce", "body": "citadine", "engine": "bi", "finish": "eco", "price": 3900},
			{"cmd": "design_model", "name": "Grand Large", "body": "berline", "engine": "4m", "finish": "luxe", "price": 11500}]:
		jeu.commande(etude)
		for i in 5:
			jeu.trimestre_suivant()
			await _attendre()
			p.fermer_fenetres()
			jeu.world.offres = jeu.world.offres.filter(func(x): return x["company"] != c.name)
	_verifier(c.active_models().size() == 3, "trois modèles en vente")
	var k := ""
	for q in E.dealer_keys(c):
		if int(c.halls[q]["places"]) == 2:
			k = q
	_verifier(k != "" and c.halls[k]["vitrine"].size() == 2, "un hall de deux places pour trois modèles (%s)" % k)

	print("Fenêtre Concessions")
	p.aller("reseau")
	await _attendre()
	var reseau = p.ecrans["reseau"]
	var txt := _textes(reseau)
	_verifier("Hall de 2 places" in txt and "sur catalogue seulement" in txt and "Remise locale" in txt and "Résultat, loyer et personnel déduits" in txt,
			"chaque concession : résultat, hall, modèles sur catalogue, remise")
	var gerer := _boutons(reseau, "Gérer la concession")
	_verifier(gerer.size() == 2, "un bouton « Gérer la concession » par concession")

	print("Gérer la concession")
	p._concession(k)
	await _attendre()
	txt = _textes(p.calque_fenetres)
	_verifier("Concession — " + D.DISTRICT[k].name in txt and "Ses acheteurs" in txt and "Ventes du dernier trimestre" in txt and "Résultat de la concession" in txt and "Par modèle" in txt,
			"bilan du dernier trimestre : ventes par modèle, recette, marge, loyer, résultat")
	_verifier("Le hall — 2 places" in txt and "Au hall" in txt and "Sur catalogue" in txt and "Prévision du trimestre" in txt, "le hall : deux modèles exposés, un sur catalogue, prévision")
	var exposer := _boutons(p.calque_fenetres, "Exposer")
	_verifier(exposer.size() == 1 and exposer[0].disabled and _boutons(p.calque_fenetres, "Retirer").size() == 2, "hall plein : « Exposer » attend qu'une place se libère")
	var absent := ""
	for m in c.active_models():
		if not c.halls[k]["vitrine"].has(m.name):
			absent = m.name
	_boutons(p.calque_fenetres, "Retirer")[0].pressed.emit()
	await _attendre()
	_verifier(not c.halls[k]["auto"] and c.halls[k]["vitrine"].size() == 1, "« Retirer » : le hall passe à la main, une place libre")
	_boutons(p.calque_fenetres, "Exposer").filter(func(b): return not b.disabled)[-1].pressed.emit()
	await _attendre()
	txt = _textes(p.calque_fenetres)
	_verifier(c.halls[k]["vitrine"].has(absent) and c.halls[k]["vitrine"].size() == 2 and ("Tenu automatiquement, ce hall donnerait" in txt or "Le hall automatique ne ferait pas mieux" in txt),
			"« Exposer » : %s entre au hall, et la fenêtre compare au hall automatique" % absent)
	var cases: Array = p.calque_fenetres.find_children("*", "CheckBox", true, false)
	cases[0].button_pressed = true
	await _attendre()
	_verifier(c.halls[k]["auto"] and c.halls[k]["vitrine"].size() == 2, "case « Tenu automatiquement » : le concessionnaire reprend la main")

	print("Agrandissement")
	txt = _textes(p.calque_fenetres)
	var cout: float = R.cout_agrandir(jeu.world, c, k)
	var agr := _boutons(p.calque_fenetres, "Agrandir le hall")
	_verifier(agr.size() == 1 and ("Une place de plus" in txt) and ("trimestres" in txt or "ne se paierait pas" in txt), "agrandir : le prix, les ventes et la marge prévues, le délai de retour")
	var caisse: float = c.cash
	agr[0].pressed.emit()
	await _attendre()
	txt = _textes(p.calque_fenetres)
	_verifier(int(c.halls[k]["places"]) == 3 and absf(caisse - c.cash - cout) < 1.0 and "Le hall — 3 places" in txt and "Toute votre gamme y est déjà exposée" in txt,
			"le hall passe à trois places : toute la gamme y tient")

	print("Remise locale")
	var e: Dictionary = R.effet(jeu.world, c, k, {"remise": 0.05})
	_verifier("Remise locale" in txt and "en vigueur" in txt and "de marge" in txt and _boutons(p.calque_fenetres, "5 %").size() == 1, "cinq taux, chacun avec ses ventes et sa marge prévues")
	_boutons(p.calque_fenetres, "5 %")[0].pressed.emit()
	await _attendre()
	_verifier(absf(float(c.halls[k]["remise"]) - 0.05) < 1e-9 and _boutons(p.calque_fenetres, "5 %")[0].disabled, "5 %% décidés (%+.1f voitures prévues)" % float(e["ventes"]))
	p.fermer_fenetres()
	jeu.trimestre_suivant()
	await _attendre()
	p.fermer_fenetres()
	var vu := false
	for m in c.active_models():
		vu = vu or float(m.last.get("remise", 0.0)) > 0.0
	_verifier(vu, "au trimestre suivant, les voitures vendues par cette concession le sont remise déduite")

	print("Dans la ville")
	p.montrer_en_ville("lot:" + jeu.lot_de(c, k))
	await _attendre()
	ville = p.ecrans["ville"]
	txt = _textes(ville)
	_verifier("remise de 5 %" in txt and _boutons(ville, "Gérer la concession").size() == 1 and "Résultat de la concession" in txt, "fiche de la concession : prix remisés, résultat, « Gérer la concession »")
	_boutons(ville, "Gérer la concession")[0].pressed.emit()
	await _attendre()
	_verifier("Concession — " + D.DISTRICT[k].name in _textes(p.calque_fenetres), "le bouton ouvre la fenêtre de la concession")
	p.fermer_fenetres()
	var rival = jeu.rivaux()[0]
	var kr: String = E.dealer_keys(rival)[0]
	p.montrer_en_ville("lot:" + jeu.lot_de(rival, kr))
	await _attendre()
	_verifier(_boutons(ville, "Gérer la concession").is_empty() and "En vitrine" in _textes(ville), "concession d'un concurrent : sa vitrine, rien à régler")

	print("Reprise")
	var photo := JSON.stringify(c.halls)
	_verifier(jeu.sauver() and jeu.charger() and JSON.stringify(jeu.joueur.halls) == photo and jeu.world.regles == jeu.REGLES, "la sauvegarde garde halls, remise et règles")
	_verifier("Les concessions une par une" in JSON.stringify(p.GUIDE), "le guide explique les concessions une par une")

	print("TOUT BON" if echecs == 0 else "%d ÉCHEC(S)" % echecs)
	quit(echecs)
