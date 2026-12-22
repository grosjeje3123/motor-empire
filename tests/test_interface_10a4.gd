# 0.10a4 dans l'interface (sous xvfb-run) : réunion de crise (chiffres, remèdes d'un clic) et page de faillite (une du
# journal, bilan de carrière, reprise au dernier état jouable). Code de sortie : nombre d'échecs.
extends SceneTree

const D = preload("res://moteur/D.gd")
const E = preload("res://moteur/moteur.gd")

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
	var ecran = p.ecrans["ville"]
	ecran.choisir_terrain(E.free_lots(jeu.world, "centre")[0])
	ecran.choisir_terrain(E.free_lots(jeu.world, "residentiel")[0])
	jeu.commande({"cmd": "found", "capacity": 200, "dealers": ecran.choisis.duplicate(), "lots": ecran.lots_choisis.duplicate()})
	ecran.mode_fondation = false
	jeu.commande({"cmd": "design_model", "name": "Familiale", "body": "break", "engine": "4s", "finish": "eco", "price": 6040, "immediate": true})
	p.debut_partie()
	p.fermer_fenetres()
	p.vitesse = 0
	var c = jeu.joueur
	for t in 5:
		jeu.trimestre_suivant()
		await _attendre()
		p.fermer_fenetres()
		jeu.world.offres = jeu.world.offres.filter(func(x): return x["company"] != c.name)

	print("Réunion de crise")
	_verifier(jeu.echeances().filter(func(it): return it[2] == "crise").is_empty(), "pas de crise tant que la dette tient sous la ligne")
	c.cash = 400000.0
	c.debt = c.credit_line() + 300000.0
	c.over_limit = 2
	c.rd_budget = 80000.0
	c.ad_budget = 40000.0
	c.last["util"] = 0.5
	var it: Array = jeu.echeances()[0]
	_verifier(it[2] == "crise" and "2 trimestres" in it[0], "l'échéance de crise passe en tête (%s)" % it[0])
	p._decider()
	await _attendre()
	_verifier(_boutons(p.decider, "Réunion de crise").size() == 1, "la colonne propose la réunion de crise")
	p._crise()
	await _attendre(3)
	var txt := _textes(p.calque_fenetres)
	_verifier("Réunion de crise" in txt and "dépasse de" in txt and "2e trimestre" in txt, "le banquier dit le dépassement et le compteur")
	var rembourser := _boutons(p.calque_fenetres, "Rembourser ")
	var revendre := _boutons(p.calque_fenetres, "Revendre ")
	_verifier(rembourser.size() == 1 and revendre.size() == 1 and _boutons(p.calque_fenetres, "Suspendre la recherche").size() == 1
			and _boutons(p.calque_fenetres, "Couper la réclame").size() == 1, "remèdes : rembourser, revendre l'usine inutile, couper recherche et réclame")
	var dette: float = c.debt
	var cash: float = c.cash
	rembourser[0].pressed.emit()
	await _attendre(3)
	_verifier(c.debt < dette and absf((dette - c.debt) - (cash - c.cash)) < 1.0 and "Réunion de crise" in _textes(p.calque_fenetres),
			"rembourser baisse la dette de ce que paie la trésorerie, la réunion se rouvre à jour (%s)" % str(dette - c.debt))
	var cap: int = c.capacity
	_boutons(p.calque_fenetres, "Revendre ")[0].pressed.emit()
	await _attendre(3)
	_verifier(c.capacity == cap - 100, "revendre les places inutiles : %d → %d" % [cap, c.capacity])
	_boutons(p.calque_fenetres, "Suspendre la recherche")[0].pressed.emit()
	await _attendre(3)
	_verifier(c.rd_budget == 0.0, "la recherche est suspendue")
	p.fermer_fenetres()
	p.interlocuteur("banquier")
	await _attendre(3)
	_verifier(_boutons(p.calque_fenetres, "Réunion de crise").size() == 1, "le banquier propose la réunion")
	p.fermer_fenetres()

	print("Faillite")
	# trois trimestres au-delà, plus un sou : le prochain bilan est le dernier
	c.cash = 0.0
	c.debt = c.credit_line() * 3.0
	c.over_limit = 3
	jeu.sauver_auto()
	jeu.trimestre_suivant()
	await _attendre(3)
	p.fermer_fenetres()
	_verifier(c.bankrupt and jeu.finie(), "faillite au quatrième trimestre au-delà")
	p._fin()
	await _attendre(3)
	txt = _textes(p.calque_fenetres)
	_verifier("MINERVA DÉPOSE LE BILAN" in txt and "Le bilan d'une carrière" in txt and "Voitures vendues" in txt and "Familiale" in txt,
			"la une de la faillite et le bilan de carrière")
	var reprendre := _boutons(p.calque_fenetres, "Reprendre au trimestre précédent")
	_verifier(reprendre.size() == 1 and _boutons(p.calque_fenetres, "Reprendre en ").size() == 1, "reprendre au trimestre précédent ou au début de la partie (%s)" % str(_boutons(p.calque_fenetres, "Reprendre en ").map(func(b): return b.text)))
	reprendre[0].pressed.emit()
	await _attendre(5)
	_verifier(p.etape == "jeu" and not jeu.finie() and not jeu.joueur.bankrupt and jeu.joueur.over_limit == 3,
			"la partie reprend au dernier état jouable : dernière chance (%d trimestres au-delà)" % jeu.joueur.over_limit)

	print("TOUT BON" if echecs == 0 else "%d ÉCHEC(S)" % echecs)
	quit(echecs)
