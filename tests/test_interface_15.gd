# Décisions permanentes et première année guidée (0.8a15), avec affichage (sous xvfb-run sans écran) : le bandeau du
# didacticiel avance quand on fait ce qu'il demande, se passe, s'arrête, survit à la sauvegarde ; l'usine, le bureau
# d'études et le catalogue proposent outillage, savoir-faire et essai de presse au plein tarif, et rappellent
# l'occasion d'un personnage quand il y en a une. Code de sortie : nombre d'échecs.
extends SceneTree

const D = preload("res://moteur/D.gd")
const E = preload("res://moteur/moteur.gd")
const O = preload("res://moteur/offres.gd")

var echecs := 0
var p
var jeu
var sons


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


func _bouton(racine: Node, debut: String) -> Button:
	for b in racine.find_children("*", "Button", true, false):
		if b.text.begins_with(debut) and b.is_visible_in_tree():
			return b
	return null


func _fonder() -> void:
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
	conc.body = "citadine"          # Montclair vend une citadine dès 1950 : il y aura un adversaire pour le match de presse
	conc.engine = "bi"
	conc.finish = "eco"
	conc.nom = "Junior"
	conc.prix = 4600
	conc.rafraichir()
	conc._lancer()
	await _attendre()
	p.fermer_fenetres()


func _trimestre() -> void:
	jeu.trimestre_suivant()
	await _attendre()
	p.fermer_fenetres()
	jeu.world.offres = jeu.world.offres.filter(func(x): return x["company"] != jeu.joueur.name)
	p._guide_maj()


func _essai() -> void:
	p = load("res://jeu/principal.tscn").instantiate()
	root.add_child(p)
	p.ville_vive = true
	jeu = root.get_node("Jeu")
	sons = root.get_node("Sons")
	await _attendre(30)
	p.fermer_fenetres()

	print("Première année guidée")
	sons.guide = true
	p._fondation_usine()
	await _attendre()
	_verifier("Première année guidée" in _textes(p.calque_fenetres), "la fondation propose la première année guidée")
	await _fonder()
	var ville = p.ecrans["ville"]
	var n: int = p._etapes_guide().size()
	# 0.10a24 : le guide commence par lancer le temps ; la ville, les concessions, l'usine, la recherche et la
	# publicité viennent après le premier bilan
	_verifier(jeu.guide_etape == 0 and p.bandeau_guide.visible and "ÉTAPE 1 SUR %d" % n in _textes(p.bandeau_guide) and "Passer au trimestre suivant" in _textes(p.bandeau_guide),
			"le bandeau s'ouvre sur la première étape : lancer le temps (%d étapes)" % n)
	var haut_zone: float = p.zone.size.y
	p.aller("catalogue")
	p._guide_maj()
	_verifier(jeu.guide_etape == 0, "ouvrir une fenêtre ne valide rien")
	p.aller("ville")
	await _trimestre()
	_verifier(jeu.guide_etape == 1 and "catalogue" in _textes(p.bandeau_guide).to_lower(), "le trimestre joué, le guide passe au bilan")
	_verifier(jeu.sauver(), "sauvegarde au milieu du guide")
	jeu.guide_etape = -1
	p._charger()
	await _attendre()
	_verifier(jeu.guide_etape == 1 and p.bandeau_guide.visible and "ÉTAPE 2" in _textes(p.bandeau_guide), "la reprise retrouve l'étape")
	ville = p.ecrans["ville"]
	for cle in ["catalogue", "finances"]:
		p.aller(cle)
		p._guide_maj()
	p.aller("ville")
	_verifier(jeu.guide_etape == 3 and "La ville" in _textes(p.bandeau_guide), "catalogue et banque vus : le guide montre la ville")
	ville._quartier("centre")
	p._guide_maj()
	_verifier(jeu.guide_etape == 4 and "Vos concessions" in _textes(p.bandeau_guide), "toucher un quartier valide l'étape : « Vos concessions »")
	_verifier(_bouton(p.bandeau_guide, "Montrer ma concession") != null, "l'étape propose d'y aller")
	_bouton(p.bandeau_guide, "Montrer ma concession").pressed.emit()
	await _attendre()
	_verifier(jeu.guide_etape == 5 and ville.selection.begins_with("lot:") and "Concession Minerva" in _textes(ville.panneau), "« Montrer ma concession » ouvre sa fiche, étape suivante : l'usine")
	p.aller("usine")
	p._guide_maj()
	_verifier(jeu.guide_etape == 6 and "La recherche" in _textes(p.bandeau_guide), "entrer dans l'usine valide l'étape")
	_verifier(p.cadre.visible and p.bandeau_guide.visible and p.bandeau_guide.get_global_rect().end.y <= p.zone.get_global_rect().position.y + 1.0,
			"le bandeau reste visible au-dessus de la fenêtre, sans la recouvrir")
	p.aller("recherche")
	p._guide_maj()
	_verifier(jeu.guide_etape == 6, "ouvrir la recherche ne suffit pas : il faut lancer un programme")
	var tech = null
	for t in D.TECHS:
		if tech == null and not jeu.joueur.techs.has(t.key) and t.year <= jeu.world.year() + 1 and E.tech_terms(jeu.world, jeu.joueur, t.key)[0]:
			tech = t
	jeu.commande({"cmd": "set_research", "tech": tech.key})
	jeu.commande({"cmd": "set_rd_budget", "amount": 40000})
	p._guide_maj()
	_verifier(jeu.guide_etape == 7, "programme lancé et financé : étape suivante")
	p._guide_passer()
	_verifier(jeu.guide_etape == 8 and "Deuxième trimestre" in _textes(p.bandeau_guide), "« Passer l'étape » saute la publicité")
	p.aller("ville")
	await _trimestre()
	_verifier(jeu.guide_etape == 9 and "terrain" in _textes(p.bandeau_guide).to_lower(), "deuxième trimestre : le guide en est aux terrains")
	_bouton(p.bandeau_guide, "Me montrer un terrain").pressed.emit()
	await _attendre()
	_verifier(ville.selection.begins_with("lot:") and jeu.occupant(ville.selection.substr(4)) == null and "Terrain à vendre" in _textes(ville.panneau),
			"« Me montrer un terrain » ouvre la fiche d'un terrain libre")
	p._guide_maj()
	p.aller("conception")
	p._guide_maj()
	p.aller("ville")
	await _trimestre()
	_verifier(jeu.guide_etape == 12 and _bouton(p.bandeau_guide, "J'ai compris") != null, "troisième trimestre : les occasions et les décisions")
	_bouton(p.bandeau_guide, "J'ai compris").pressed.emit()
	_bouton(p.bandeau_guide, "Terminer").pressed.emit()
	await _attendre(25)
	_verifier(jeu.guide_etape == -1 and not p.bandeau_guide.visible, "« Terminer » referme le guide")
	_verifier(p.zone.size.y > haut_zone, "la ville reprend toute la hauteur")
	sons.guide = false
	await _fonder()
	_verifier(jeu.guide_etape == -1 and not p.bandeau_guide.visible, "case décochée : pas de guide à la partie suivante")
	sons.guide = true
	await _fonder()
	_verifier(jeu.guide_etape == 0 and p.bandeau_guide.visible, "case cochée : le guide revient")
	# un joueur qui ne suit pas le guide : il se retire de lui-même une fois la première année passée
	for i in 6:
		await _trimestre()
	await _attendre(25)
	_verifier(jeu.world.t == 6 and jeu.guide_etape == -1 and not p.bandeau_guide.visible, "guide ignoré : il se retire au T3 1951")
	await _fonder()
	p._guide_arreter()
	_verifier(jeu.guide_etape == -1 and not p.bandeau_guide.visible, "« Arrêter le guide » le ferme pour de bon")
	ville = p.ecrans["ville"]

	print("Usine : moderniser l'outillage à tout moment")
	jeu.joueur.cash += 3000000.0
	await _trimestre()
	p.aller("usine")
	await _attendre()
	var usine = p.ecrans["production"]
	usine.section = "moderniser"            # 0.10 : la modernisation a son bouton
	usine.rafraichir()
	await _attendre()
	var txt := _textes(usine)
	var plein := O.permanente(jeu.world, jeu.joueur, "outillage")
	_verifier("POSSIBLES À TOUT MOMENT" in txt and "Moderniser l'outillage" in txt and "remboursé en" in txt and not plein.is_empty(), "la fenêtre de l'usine propose la modernisation, avec son délai de remboursement")
	var b := _bouton(usine, "Moderniser — ")
	_verifier(b != null and not b.disabled and load("res://moteur/fmt.gd").money(plein["cout"]) in b.text, "bouton au plein tarif (%s)" % (b.text if b else "absent"))
	# le directeur a un devis en attente : la fenêtre le rappelle, moins cher
	jeu.joueur.last["util"] = 1.0
	jeu.joueur.offres_mem["util_1"] = 1.0
	var devis := O._outillage(jeu.world, jeu.joueur)
	jeu.world.offre_seq += 1
	devis["id"] = jeu.world.offre_seq
	devis["company"] = jeu.joueur.name
	devis["t"] = jeu.world.t
	devis["expire"] = jeu.world.t + 1
	jeu.world.offres.append(devis)
	usine.rafraichir()
	await _attendre()
	txt = _textes(usine)
	_verifier("Occasion." in txt and _bouton(usine, "Étudier son devis") != null and _bouton(usine, "Moderniser au plein tarif") != null and devis["cout"] < plein["cout"],
			"devis du directeur en attente : rappelé, à %.0f contre %.0f" % [devis["cout"], plein["cout"]])
	_bouton(usine, "Étudier son devis").pressed.emit()
	await _attendre()
	_verifier("Une offre à étudier" in _textes(p.calque_fenetres), "« Étudier son devis » ouvre la carte de l'offre")
	p.fermer_fenetres()
	jeu.world.offres.erase(devis)
	usine.rafraichir()
	await _attendre()
	var journal: int = jeu.world.journal.size()
	_bouton(usine, "Moderniser — ").pressed.emit()
	await _attendre()
	_verifier(jeu.joueur.outillage_n == 1 and jeu.world.journal.size() == journal + 1 and "Outillage modernisé" in jeu.world.journal[-1][1], "décidé depuis la fenêtre : outillage modernisé, noté au journal")
	usine.section = "chaine"              # 0.15a5 : l'atelier dessiné n'est plus que dans « Produire » et « La chaîne »
	usine.rafraichir()
	await _attendre()
	var chaine = usine.find_children("*", "", true, false).filter(func(x): return x.get_script() == load("res://jeu/chaine.gd"))
	_verifier(not chaine.is_empty() and "Chantier" in chaine[0].arret, "la chaîne montre le chantier")

	print("Bureau d'études : acheter un savoir-faire")
	while jeu.world.t < 8:
		await _trimestre()
	jeu.joueur.cash += 3000000.0
	p.aller("recherche")
	await _attendre()
	var rech = p.ecrans["recherche"]
	var cible = null
	for t in D.TECHS:
		if cible == null and not O.permanente(jeu.world, jeu.joueur, "transfert", t.key).is_empty():
			cible = t
	_verifier(cible != null, "en 1952, un savoir-faire est à vendre (%s)" % (cible.name if cible else "aucun"))
	if cible != null:
		rech.categorie = cible.kind
		rech.rafraichir()
		await _attendre()
		var ba := _bouton(rech, "Acheter le savoir-faire")
		_verifier(ba != null and not ba.disabled, "bouton « %s »" % (ba.text if ba else "absent"))
		ba.pressed.emit()
		await _attendre()
		_verifier(jeu.joueur.techs.has(cible.key) and "Savoir-faire acheté" in jeu.world.journal[-1][1], "acheté : %s est maîtrisée" % cible.name)

	print("Catalogue : essai de presse")
	p.aller("catalogue")
	await _attendre()
	var cat = p.ecrans["catalogue"]
	var be := _bouton(cat, "Essai de presse")
	_verifier(be != null and not be.disabled, "bouton « Essai de presse… » sur la Junior")
	be.pressed.emit()
	await _attendre()
	txt = _textes(p.calque_fenetres)
	_verifier("Faire essayer la Junior par la presse" in txt and ("favori" in txt or "serré" in txt or "outsider" in txt) and "Inviter la journaliste" in txt, "la fenêtre donne l'adversaire, le pronostic et le prix")
	var rep: float = jeu.joueur.reputation
	_bouton(p.calque_fenetres, "Inviter la journaliste").pressed.emit()
	await _attendre()
	_verifier(absf(absf(jeu.joueur.reputation - rep) - 5.0) < 0.01 and "match" in jeu.world.journal[-1][1].to_lower(), "verdict : réputation %+.0f (%s)" % [jeu.joueur.reputation - rep, jeu.world.journal[-1][1]])
	cat.rafraichir()
	await _attendre()
	be = _bouton(cat, "Essai de presse")
	_verifier(be != null and be.disabled and "trimestre" in be.tooltip_text, "ensuite le bouton attend un an (%s)" % (be.tooltip_text if be else ""))
	await _trimestre()
	p.aller("finances")
	await _attendre()
	_verifier("Essai de presse" in _textes(p.ecrans["finances"]) and "Savoir-faire acheté" in _textes(p.ecrans["finances"]), "le compte de résultat montre l'essai et le savoir-faire")
	p._guide()
	await _attendre()
	_verifier("Les décisions permanentes" in _textes(p.calque_fenetres) and "La première année guidée" in _textes(p.calque_fenetres), "le guide du joueur est à jour")
	p.fermer_fenetres()
	print("TOUT BON" if echecs == 0 else "%d ÉCHEC(S)" % echecs)
	quit(echecs)
