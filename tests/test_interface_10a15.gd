# 0.10a15 dans l'interface (sous xvfb-run) : règles 0.10 vues du joueur. Série anniversaire et abandon de prototype
# au catalogue, prêt de sauvetage à la réunion de crise, délai de faillite selon la difficulté, carrière de fer.
# Code de sortie : nombre d'échecs.
extends SceneTree

const E = preload("res://moteur/moteur.gd")
const D = preload("res://moteur/D.gd")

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


func _boutons(racine: Node, debut: String) -> Array:
	return racine.find_children("*", "Button", true, false).filter(func(b): return b.text.begins_with(debut) and b.is_visible_in_tree())


func _textes(racine: Node) -> String:
	var out := ""
	for e in racine.get_children():
		if e is CanvasItem and not e.is_visible_in_tree():
			continue
		if e is RichTextLabel:
			out += e.get_parsed_text() + "\n"
		elif e is Label or e is Button:
			out += e.text + "\n"
		out += _textes(e)
	return out


func _essai() -> void:
	p = load("res://jeu/principal.tscn").instantiate()
	root.add_child(p)
	p.ville_vive = true
	jeu = root.get_node("Jeu")
	root.get_node("Sons").guide = false
	await _attendre(30)
	p.fermer_fenetres()
	p._fondation_usine()
	await _attendre(3)
	_verifier(_boutons(p.calque_fenetres, "Difficile").size() == 1 and "deux trimestres" not in _textes(p.calque_fenetres), "le choix de la difficulté")
	_boutons(p.calque_fenetres, "Difficile")[0].pressed.emit()
	await _attendre(2)
	_verifier("Faillite après 2 trimestres de suite" in _textes(p.calque_fenetres), "la difficulté dit le délai de faillite")
	_verifier(_boutons(p.calque_fenetres, "Carrière de fer").size() == 1, "l'option carrière de fer")
	jeu.nouvelle_partie("Minerva", 7)
	_verifier(jeu.world.regles == "0.10" and jeu.joueur.delai_faillite == 2, "nouvelle partie en règles 0.10, faillite au 2e trimestre en difficile")
	jeu.regler_difficulte("normal")
	_verifier(jeu.joueur.delai_faillite == 4, "normal : 4")
	p._fondation_quartiers()
	var ecran = p.ecrans["ville"]
	ecran.choisir_terrain(E.free_lots(jeu.world, "centre")[0])
	ecran.choisir_terrain(E.free_lots(jeu.world, "residentiel")[0])
	jeu.commande({"cmd": "found", "capacity": 200, "dealers": ecran.choisis.duplicate(), "lots": ecran.lots_choisis.duplicate()})
	ecran.mode_fondation = false
	jeu.commande({"cmd": "design_model", "name": "Familiale", "body": "break", "engine": "4s", "finish": "eco", "price": 6040, "immediate": true})
	jeu.commande({"cmd": "design_model", "name": "Ville", "body": "citadine", "engine": "4s", "finish": "eco", "price": 4200})
	p.debut_partie()
	p.fermer_fenetres()
	p.vitesse = 0
	await _attendre(5)

	print("Catalogue")
	p.aller("catalogue")
	await _attendre(5)
	var bs: Array = _boutons(p, "Série anniversaire…")
	_verifier(bs.size() == 1 and bs[0].disabled and "ans de carrière" in bs[0].tooltip_text, "série anniversaire : pas encore (%s)" % (bs[0].tooltip_text if bs.size() > 0 else "?"))
	var fam = jeu.joueur.models[0]
	fam.q_on_sale = 12
	fam.sold_total = 2000
	p.ecrans["catalogue"].rafraichir()
	await _attendre(3)
	bs = _boutons(p, "Série anniversaire…")
	_verifier(bs.size() == 1 and not bs[0].disabled, "série anniversaire possible")
	bs[0].pressed.emit()
	await _attendre(3)
	_verifier("une seule fois pour ce modèle" in _textes(p.calque_fenetres), "sa fenêtre explique coût et effet")
	_boutons(p.calque_fenetres, "Lancer la série anniversaire")[0].pressed.emit()
	await _attendre(3)
	_verifier(fam.serie_t == jeu.world.t, "série lancée")
	p.ecrans["catalogue"].rafraichir()
	await _attendre(3)
	_verifier("Série anniversaire : encore 4 trimestre(s)" in _textes(p), "le catalogue le rappelle")
	var ba: Array = _boutons(p, "Abandonner le prototype…")
	_verifier(ba.size() == 1, "le prototype de la Ville peut s'abandonner")
	if ba.size() == 1:
		ba[0].pressed.emit()
		await _attendre(3)
		_boutons(p.calque_fenetres, "Abandonner le prototype")[0].pressed.emit()
		await _attendre(3)
		_verifier(jeu.joueur.in_dev().is_empty(), "abandonné")

	print("Ateliers de l'usine")
	p.aller("production")
	await _attendre(3)
	var ba_sec: Array = _boutons(p, "Ateliers")
	_verifier(ba_sec.size() == 1, "la section Ateliers de l'usine")
	ba_sec[0].pressed.emit()
	await _attendre(3)
	var bb: Array = _boutons(p, "Bâtir (")
	_verifier(bb.size() == 5, "cinq ateliers à bâtir (%d)" % bb.size())
	jeu.joueur.cash += 2000000.0
	p.ecrans["production"].rafraichir()
	await _attendre(3)
	bb = _boutons(p, "Bâtir (")
	var cout_avant: float = E.unit_cost(jeu.joueur.models[0].spec, jeu.joueur, jeu.world, 0)
	bb[0].pressed.emit()
	await _attendre(3)
	_verifier(jeu.joueur.ateliers.size() == 1 and "Bâti." in _textes(p), "un atelier bâti (%s)" % ", ".join(jeu.joueur.ateliers))
	_verifier(E.unit_cost(jeu.joueur.models[0].spec, jeu.joueur, jeu.world, 0) < cout_avant or jeu.joueur.ateliers[0] != "emboutissage", "son effet compte")
	jeu.commande({"cmd": "build_workshop", "kind": "cantine"})
	p.aller("ville")
	await _attendre(5)
	var cantine = p.ecrans["ville"].carte.ville.ateliers_usine.get("usine_joueur", {}).get("cantine")
	_verifier(cantine != null and cantine.visible, "la cantine se voit dans la cour de l'usine")

	print("Bellandi")
	var IA = load("res://moteur/ia.gd")
	var t_garde: int = jeu.world.t
	jeu.world.t = 32
	IA.nouveaux_venus(jeu.world)
	var bel = null
	for co in jeu.world.companies:
		if co.name == "Bellandi":
			bel = co
	_verifier(bel != null and jeu.couleur(bel) == jeu.COULEUR_BELLANDI and jeu.marque_sprite(bel) == "elegance", "Bellandi : rouge, sur les planches repeintes")
	if bel != null:
		p.ecrans["ville"].carte.rafraichir()
		await _attendre(3)
		var conc: Dictionary = p.ecrans["ville"].carte._concessions
		var siennes := 0
		for id in conc:
			if jeu.occupant(id) == bel:
				siennes += 1
				var avec_voiture: bool = String(conc[id].get_meta("cle", "")).split("|")[1] != ""
				_verifier(not avec_voiture or conc[id].get_child(0).material != null, "sa voiture en vitrine est peinte en rouge")
		_verifier(siennes == 2, "ses deux concessions en ville")
		_verifier(bel in jeu.rivaux() and jeu.entreprise_usine("usine_rival") != bel and jeu.entreprise_usine("usine_rival_2") != bel, "pas d'usine en ville : Montclair et Adler gardent les leurs")
		jeu.world.t = 35
		p.salon()
		await _attendre(3)
		_verifier("Bellandi" in _textes(p.calque_fenetres), "au Salon")
		p.fermer_fenetres()
	jeu.world.t = t_garde

	print("Crise et sauvetage")
	var c = jeu.joueur
	c.debt = c.credit_line() + 1500000.0
	c.over_limit = 1
	p.aller("ville")
	p._crise()
	await _attendre(3)
	var txt: String = _textes(p.calque_fenetres)
	_verifier("la faillite tombe au quatrième" in txt and "quatre trimestres de suite" in txt, "le délai normal (quatre) dans la réunion")
	var bp: Array = _boutons(p.calque_fenetres, "Prêt de sauvetage")
	_verifier(bp.size() == 1, "la banque propose le prêt de sauvetage")
	if bp.size() == 1:
		bp[0].pressed.emit()
		await _attendre(3)
		_verifier(c.over_limit == 0 and c.sauvetage_t == jeu.world.t and c.debt < c.credit_line(), "sauvé, compteur à zéro")
	p.fermer_fenetres()
	p._crise()
	await _attendre(3)
	_verifier(_boutons(p.calque_fenetres, "Prêt de sauvetage").is_empty(), "une seule fois")
	p.fermer_fenetres()

	print("Carrière de fer")
	jeu.fer = true
	_verifier(not jeu.sauver() and not jeu.sauver_emplacement(2), "pas de sauvegarde à la main")
	var dossier: String = jeu.dossier_partie()
	jeu.sauver_auto()
	var tri := 0
	if DirAccess.dir_exists_absolute(dossier):
		for f in DirAccess.get_files_at(dossier):
			if f.begins_with("trimestre_") and f.ends_with(".json"):
				tri += 1
	_verifier(tri == 0 and FileAccess.file_exists(jeu.FICHIER_AUTO), "une seule automatique, pas de trimestres tournants")
	_verifier(jeu.charger(jeu.FICHIER_AUTO) and jeu.fer, "la partie reprise reste en carrière de fer")
	c = jeu.joueur
	c.bankrupt = true
	p._faillite()
	await _attendre(3)
	_verifier(_boutons(p.calque_fenetres, "Reprendre").is_empty() and "pas de retour en arrière" in _textes(p.calque_fenetres), "la faillite est définitive")
	print("TOUT BON" if echecs == 0 else "%d ÉCHEC(S)" % echecs)
	quit(echecs)
