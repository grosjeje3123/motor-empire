# Partie complète jouée par l'interface, au hasard (graine fixe) : chaque trimestre par « Trimestre suivant »,
# réponse au hasard à chaque offre (dans le rapport ou par le panneau « À décider »), visite des six espaces et de
# l'équipe, sauvegarde et reprise en cours de route, jusqu'au bilan de 1960. Vérifie que la partie va au bout ;
# les erreurs de script éventuelles sont relevées par tests/lancer_tests.sh dans le journal.
# Code de sortie : nombre d'échecs.
extends SceneTree

const D = preload("res://moteur/D.gd")
const O = preload("res://moteur/offres.gd")
const E = preload("res://moteur/moteur.gd")

var echecs := 0
var p
var jeu
var hasard := RandomNumberGenerator.new()
var reponses := {"oui": 0, "non": 0}
var types := {}


func _initialize() -> void:
	_essai.call_deferred()


func _verifier(cond: bool, quoi: String) -> void:
	print(("  ok      " if cond else "  ÉCHEC   ") + quoi)
	if not cond:
		echecs += 1


func _attendre(n: int = 2) -> void:
	for i in n:
		await process_frame


func _boutons(racine: Node, texte: String, out: Array) -> Array:
	for e in racine.get_children():
		if e is Button and e.text == texte and e.is_visible_in_tree() and not e.disabled:
			out.append(e)
		_boutons(e, texte, out)
	return out


## Répond au hasard à toutes les offres visibles dans les fenêtres ouvertes.
func _repondre() -> void:
	var fen: Node = p.calque_fenetres
	var oui := _boutons(fen, "Accepter", [])
	var non := _boutons(fen, "Décliner", [])
	for i in non.size():
		var accepter: bool = i < oui.size() and hasard.randf() < 0.6
		if accepter:
			oui[i].pressed.emit()
		else:
			non[i].pressed.emit()
		reponses["oui" if accepter else "non"] += 1
		await _attendre(1)


func _essai() -> void:
	hasard.seed = 20261218
	p = load("res://jeu/principal.tscn").instantiate()
	root.add_child(p)
	p.ville_vive = true
	jeu = root.get_node("Jeu")
	await _attendre(30)
	p.fermer_fenetres()

	p._fondation_usine()
	await _attendre()
	p._fondation_quartiers()
	var ville = p.ecrans["ville"]
	ville.choisir_terrain(E.free_lots(jeu.world, "residentiel")[0])
	ville.choisir_terrain(E.free_lots(jeu.world, "ouvrier")[0])
	jeu.commande({"cmd": "found", "capacity": 200, "dealers": ville.choisis.duplicate(), "lots": ville.lots_choisis.duplicate()})
	ville.mode_fondation = false
	ville.carte.surlignes = []
	p._fondation_voiture()
	var conc = p.ecrans["conception"]
	conc.body = "berline"
	conc.engine = "4s"
	conc.finish = "eco"
	conc.nom = "Aronde"
	conc.prix = 5600
	conc.rafraichir()
	conc._lancer()
	await _attendre()
	p.fermer_fenetres()
	jeu.commande({"cmd": "set_rd_budget", "amount": 80000}, false)
	jeu.commande({"cmd": "set_ad_budget", "amount": 15000}, false)
	jeu.rapports_importants = false
	_verifier(p.etape == "jeu" and jeu.world.regles == jeu.REGLES, "partie fondée")

	var trimestres := 0
	var repris := 0
	while not jeu.finie() and trimestres < 60:
		trimestres += 1
		p._suivant()
		await _attendre()
		for o in jeu.offres():
			types[o["type"]] = types.get(o["type"], 0) + 1
		await _repondre()
		p.fermer_fenetres()
		# de temps en temps, l'offre est étudiée depuis le panneau
		if not jeu.offres().is_empty() and hasard.randf() < 0.5:
			for x in p.decider.find_children("*", "Button", true, false):       # 0.16a4 : une offre repliée s'ouvre d'abord
				if String(x.get_meta("attention_ligne", "")).begins_with("offre:"):
					x.pressed.emit()
					break
			var b := _boutons(p.decider, "Étudier l'offre", [])
			if not b.is_empty():
				b[0].pressed.emit()
				await _attendre()
				await _repondre()
				p.fermer_fenetres()
		if trimestres % 4 == 0:
			for e in p.ECRANS:
				p.aller(e[0])
				await _attendre(1)
			p._annuaire()
			await _attendre(1)
			p.fermer_fenetres()
		if trimestres % 12 == 6:
			var t: int = jeu.world.t
			jeu.sauver()
			p._charger()
			await _attendre()
			if jeu.world.t == t:
				repris += 1
		if trimestres % 9 == 0 and jeu.joueur.cash > 600000:     # un peu de croissance pour varier les situations
			jeu.commande({"cmd": "change_capacity", "delta": 50}, false)
	print("  %d trimestres, réponses : %d oui, %d non ; offres vues : %s" % [trimestres, reponses["oui"], reponses["non"], types])
	_verifier(jeu.finie(), "la partie va jusqu'au bout (fin 1960 ou faillite)")
	_verifier(repris == 4 or jeu.finie() and repris >= 3, "%d reprises de sauvegarde en cours de partie" % repris)
	_verifier(reponses["oui"] + reponses["non"] >= 4, "des offres sont arrivées et ont reçu une réponse")
	p.fermer_fenetres()
	p._fin()
	await _attendre(3)
	_verifier(p.calque_fenetres.get_child_count() > 0 or p.etape == "fin", "le bilan s'ouvre")
	print("TOUT BON" if echecs == 0 else "%d ÉCHEC(S)" % echecs)
	quit(echecs)
