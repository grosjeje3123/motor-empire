# Coups bas dans l'interface (0.9a1), avec affichage (sous xvfb-run sans écran) : dossier d'un concurrent depuis la
# fenêtre des concessions et depuis son usine, trois coups avec leurs chiffres, issue annoncée et notée au journal,
# projets révélés par l'espion, service de sécurité, compte de résultat. Code de sortie : nombre d'échecs.
extends SceneTree

const D = preload("res://moteur/D.gd")
const E = preload("res://moteur/moteur.gd")
const K = preload("res://moteur/coups.gd")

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
	ville.choisir_terrain(E.free_lots(jeu.world, "ouvrier")[0])
	jeu.commande({"cmd": "found", "capacity": 200, "dealers": ville.choisis.duplicate(), "lots": ville.lots_choisis.duplicate()})
	ville.mode_fondation = false
	ville.carte.surlignes = []
	p._fondation_voiture()
	var conc = p.ecrans["conception"]
	conc.body = "citadine"
	conc.engine = "bi"
	conc.finish = "eco"
	conc.nom = "Junior"
	conc.prix = 4600
	conc.rafraichir()
	conc._lancer()
	await _attendre()
	p.fermer_fenetres()
	_verifier(jeu.world.regles == jeu.REGLES and jeu.world.coups_actifs(), "une nouvelle partie se joue en règles 0.9")
	jeu.joueur.cash += 2000000.0
	for i in 2:
		jeu.trimestre_suivant()
		await _attendre()
		p.fermer_fenetres()
		jeu.world.offres = jeu.world.offres.filter(func(x): return x["company"] != jeu.joueur.name)

	print("Dossier d'un concurrent")
	p.aller("concurrents")             # 0.10a18 : onglet « Concurrents et ville » de la fenêtre Concessions
	await _attendre()
	var reseau = p.ecrans["concurrents"]
	var txt := _textes(reseau)
	_verifier("Service de sécurité" in txt and _boutons(reseau, "Ouvrir son dossier").size() == 2, "fenêtre Concessions : service de sécurité et un dossier par concurrent")
	_boutons(reseau, "Ouvrir son dossier")[0].pressed.emit()
	await _attendre()
	var rival = jeu.rivaux()[0]
	txt = _textes(p.calque_fenetres)
	_verifier("Dossier " + rival.name in txt and "Espionnage industriel" in txt and "Débauchage d'un ingénieur" in txt and "Sabotage de l'usine" in txt
			and "Chance de réussir" in txt and "Risque d'être découvert" in txt and "on n'en sait rien" in txt, "le dossier %s : trois coups, chances et risques, projets inconnus" % rival.name)
	var tenter := _boutons(p.calque_fenetres, "Tenter")
	_verifier(tenter.size() == 3, "trois boutons « Tenter »")
	var ch := K.chiffres(jeu.world, jeu.joueur, "espionnage", rival)
	var journal: int = jeu.world.journal.size()
	tenter[0].pressed.emit()
	await _attendre()
	txt = _textes(p.calque_fenetres)
	_verifier("Espionnage" in txt and "Dépense du trimestre" in txt and jeu.world.journal.size() == journal + 1 and int(jeu.joueur.coups_mem.get("_", -1)) == jeu.world.t,
			"le coup est tenté, l'issue annoncée et notée au journal (%s)" % jeu.world.journal[-1][1].left(70))
	_boutons(p.calque_fenetres, "Rouvrir le dossier")[0].pressed.emit()
	await _attendre()
	tenter = _boutons(p.calque_fenetres, "Tenter")
	_verifier(tenter.all(func(b): return b.disabled) and "Un seul coup par trimestre" in _textes(p.calque_fenetres), "plus rien à tenter ce trimestre")
	p.fermer_fenetres()
	# projets révélés : on force un espionnage réussi, puis un modèle à l'étude chez le concurrent
	jeu.joueur.espions[rival.name] = jeu.world.t + 4
	p._dossier(rival)
	await _attendre()
	_verifier("notre informateur" in _textes(p.calque_fenetres), "espionnage réussi : le dossier donne ses projets")
	p.fermer_fenetres()
	p.aller("ville")
	ville.selection = jeu.usine_de(rival)
	ville.rafraichir()
	await _attendre()
	_verifier(_boutons(ville.panneau, "Ouvrir le dossier").size() == 1, "toucher l'usine d'un concurrent propose son dossier")

	print("Service de sécurité")
	p.aller("concurrents")
	await _attendre()
	var cases: Array = reseau.find_children("*", "CheckBox", true, false).filter(func(x): return "sécurité" in x.text and x.is_visible_in_tree())
	_verifier(cases.size() == 1 and not jeu.joueur.securite, "case « Engager un service de sécurité »")
	cases[0].button_pressed = true
	await _attendre()
	_verifier(jeu.joueur.securite, "cochée : le service est engagé")
	jeu.trimestre_suivant()
	await _attendre()
	p.fermer_fenetres()
	p.aller("finances")
	await _attendre()
	_verifier("Affaires réservées" in _textes(p.ecrans["finances"]) and jeu.joueur.last.get("coups", 0.0) >= ch["cout"] * 0.3, "le compte de résultat montre les affaires réservées (%.0f)" % jeu.joueur.last.get("coups", 0.0))
	_verifier(jeu.sauver() and jeu.charger() and jeu.joueur.securite and jeu.joueur.coups_mem.has("espionnage|" + rival.name) and jeu.world.regles == jeu.REGLES,
			"la sauvegarde garde le service, les coups tentés et les règles")
	p._guide()
	await _attendre()
	_verifier("Les coups bas" in _textes(p.calque_fenetres), "le guide du joueur explique les coups bas")
	p.fermer_fenetres()
	print("TOUT BON" if echecs == 0 else "%d ÉCHEC(S)" % echecs)
	quit(echecs)
