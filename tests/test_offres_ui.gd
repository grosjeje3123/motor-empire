# Interface des offres (règles 0.8), avec affichage (sous xvfb-run sans écran) : panneau « À décider »,
# fenêtre d'offre, boutons Accepter / Décliner, raison d'un refus, carte d'offre dans le rapport, ligne de flotte
# du rapport, avertissement au retrait d'un modèle qui livre une flotte, sauvegarde et reprise avec une offre en
# attente, bouton « Décision ▶| ». Code de sortie : nombre d'échecs.
extends SceneTree

const D = preload("res://moteur/D.gd")
const O = preload("res://moteur/offres.gd")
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


## Premier bouton visible dont le texte est exactement celui-là, sous ce nœud.
func _bouton(racine: Node, texte: String) -> Button:
	for e in racine.get_children():
		if e is Button and e.text == texte and e.is_visible_in_tree():
			return e
		var b := _bouton(e, texte)
		if b != null:
			return b
	return null


## Tout le texte affiché sous ce nœud (étiquettes et textes enrichis).
func _textes(racine: Node) -> String:
	var out := ""
	for e in racine.get_children():
		if e is CanvasItem and not e.is_visible_in_tree():
			continue
		if e is RichTextLabel:
			out += e.get_parsed_text() + "\n"
		elif e is Label:
			out += e.text + "\n"
		out += _textes(e)
	return out


func _offre(o: Dictionary) -> Dictionary:
	var w = jeu.world
	# une seule offre en attente à la fois : celle que le jeu a pu proposer de lui-même au trimestre précédent (selon la
	# graine de la partie : un rallye en fin d'année, par exemple) céderait sinon son bouton « Accepter » à l'essai
	w.offres = w.offres.filter(func(x): return x["company"] != jeu.joueur.name)
	w.offre_seq += 1
	o["id"] = w.offre_seq
	o["company"] = jeu.joueur.name
	o["t"] = w.t
	o["expire"] = w.t + 1
	w.offres.append(o)
	return o


## 0.16a4 : une seule affaire est développée dans la colonne ; si l'offre est repliée, on touche sa ligne.
func _etudier() -> Button:
	var b := _bouton(p.decider, "Étudier l'offre")
	if b != null:
		return b
	for x in p.decider.find_children("*", "Button", true, false):
		if String(x.get_meta("attention_ligne", "")).begins_with("offre:"):
			x.pressed.emit()
			return _bouton(p.decider, "Étudier l'offre")
	return null


func _essai() -> void:
	p = load("res://jeu/principal.tscn").instantiate()
	root.add_child(p)
	p.ville_vive = true
	jeu = root.get_node("Jeu")
	await _attendre(30)
	p.fermer_fenetres()

	print("Fondation")
	p._fondation_usine()
	await _attendre()
	p._fondation_quartiers()
	var ville = p.ecrans["ville"]
	ville.choisir_terrain(E.free_lots(jeu.world, "residentiel")[0])
	ville.choisir_terrain(E.free_lots(jeu.world, "centre")[0])
	jeu.commande({"cmd": "found", "capacity": 200, "dealers": ville.choisis.duplicate(), "lots": ville.lots_choisis.duplicate()})
	ville.mode_fondation = false
	ville.carte.surlignes = []
	p._fondation_voiture()
	var conc = p.ecrans["conception"]
	conc.body = "break"
	conc.engine = "4s"
	conc.finish = "eco"
	conc.nom = "Familiale"
	conc.prix = 6040
	conc.rafraichir()
	conc._lancer()
	await _attendre()
	p.fermer_fenetres()
	jeu.world.offres.clear()
	_verifier(p.etape == "jeu" and jeu.world.regles == jeu.REGLES and jeu.joueur.models.size() == 1, "partie 0.9 fondée avec une voiture")
	jeu.trimestre_suivant()
	await _attendre()
	p.fermer_fenetres()
	jeu.world.offres = jeu.world.offres.filter(func(x): return x["company"] != jeu.joueur.name)

	print("Panneau « À décider » et fenêtre d'offre")
	var o := _offre({"type": "flotte", "qui": "maire", "client": "la commune", "body": "break", "qte": 60, "prix": 5000.0, "delai": 3})
	p._maj()
	await _attendre()
	var etudier := _etudier()
	_verifier(etudier != null and "À votre attention" in _textes(p.decider), "le panneau montre l'offre avec « Étudier l'offre »")
	if etudier != null:
		etudier.pressed.emit()
	await _attendre()
	var fen: Node = p.calque_fenetres
	var oui := _bouton(fen, "Accepter")
	_verifier(oui != null and not oui.disabled and "La commune veut renouveler" in _textes(fen), "la fenêtre d'offre s'ouvre, Accepter actif")
	if oui != null:
		oui.pressed.emit()
	await _attendre()
	_verifier(jeu.joueur.contrats.size() == 1 and jeu.offres().is_empty(), "Accepter crée la commande et retire l'offre")
	_verifier("Commande acceptée" in _textes(fen) and _bouton(fen, "Accepter") == null, "la carte affiche la confirmation à la place des boutons")
	_verifier(String(jeu.world.journal[-1][1]).begins_with("Commande acceptée"), "la réponse entre au journal")
	p.fermer_fenetres()
	p._maj()
	await _attendre()
	_verifier(_etudier() == null, "l'offre traitée quitte « À votre attention »")
	p._agenda()
	await _attendre()
	_verifier("Flotte pour la commune" in _textes(p.calque_fenetres), "la livraison est au calendrier du bureau")
	p.fermer_fenetres()

	print("Rapport : livraison de flotte")
	jeu.rapports_importants = false
	p._suivant()
	await _attendre()
	_verifier(fen.get_child_count() > 0 and "flotte)" in _textes(fen), "le rapport compte les voitures livrées à la flotte")
	_verifier("aux flottes" in _textes(fen), "« Vos ventes » distingue les voitures livrées aux flottes")
	_verifier(p.stats["debt_l"].text == "Dette", "le bandeau a sa colonne « Dette » (affichée quand il y en a, 0.10a23)")
	p.fermer_fenetres()

	print("Retrait d'un modèle qui livre une flotte")
	p.aller("catalogue")
	await _attendre()
	p.ecrans["catalogue"]._retirer(0)
	await _attendre()
	_verifier("commande de flotte" in _textes(fen) and "pénalité" in _textes(fen), "la confirmation de retrait prévient de la pénalité")
	var annuler := _bouton(fen, "Annuler")
	if annuler != null:
		annuler.pressed.emit()
	await _attendre()
	_verifier(jeu.joueur.active_models().size() == 1, "Annuler ne retire rien")

	print("Offre impossible : la raison est donnée")
	o = _offre({"type": "outillage", "qui": "directeur_usine", "gain": 0.04, "cout": 1.0e9})
	p._maj()
	await _attendre()
	etudier = _etudier()
	if etudier != null:
		etudier.pressed.emit()
	await _attendre()
	oui = _bouton(fen, "Accepter")
	_verifier(oui != null and oui.disabled and "Financement insuffisant" in _textes(fen), "Accepter grisé, avec « Financement insuffisant »")
	_verifier("chantier immobilise" in _textes(fen) and "frais du trimestre" in _textes(fen),
			"la carte du directeur d'usine annonce le chantier et une dépense du trimestre")
	var non := _bouton(fen, "Décliner")
	if non != null:
		non.pressed.emit()
	await _attendre()
	_verifier(jeu.offres().is_empty() and "Modernisation écartée" in _textes(fen), "Décliner retire l'offre")
	p.fermer_fenetres()

	print("Revendication du personnel")
	o = _offre({"type": "revendication", "qui": "delegue", "prime": 30000.0})
	p._maj()
	await _attendre()
	etudier = _etudier()
	if etudier != null:
		etudier.pressed.emit()
	await _attendre()
	var txt := _textes(fen)
	_verifier("Marcel Dewaele" in txt and "prime exceptionnelle" in txt and "risque de grève" in txt and "En moyenne, refuser coûte" in txt,
			"la carte du délégué donne la prime, le risque et le coût moyen d'un refus")
	var risque_avant: float = D.OFFRES["revendication"]["risque"]
	D.OFFRES["revendication"]["risque"] = 1.0
	non = _bouton(fen, "Décliner")
	if non != null:
		non.pressed.emit()
	await _attendre()
	D.OFFRES["revendication"]["risque"] = risque_avant
	_verifier("débraye" in _textes(fen) and jeu.joueur.greve_t == jeu.world.t, "refuser (risque forcé) : grève annoncée sur la carte")
	p.fermer_fenetres()
	p._suivant()
	await _attendre()
	_verifier(jeu.raison(jeu.dernier_rapport) == "grève" or fen.get_child_count() > 0, "le rapport du trimestre de grève s'ouvre")
	p.fermer_fenetres()

	print("Terrain à prix d'ami")
	var tr: Dictionary = O._terrain(jeu.world, jeu.joueur)
	if tr.is_empty():          # pas de quartier rentable à ce moment de la partie : on en construit une à la main
		for d in D.DISTRICTS:
			if not jeu.joueur.dealers.has(d.key) and not jeu.E.free_lots(jeu.world, d.key).is_empty():
				var id: String = jeu.E.free_lots(jeu.world, d.key)[0]
				tr = {"type": "terrain", "qui": "maire", "district": d.key, "lot": id, "prix": 30000.0, "prix_normal": jeu.E.dealer_cost(jeu.world, id)}
				break
	o = _offre(tr)
	p._fenetre_offre(o)
	await _attendre()
	txt = _textes(fen)
	_verifier("Jacques Morel" in txt and "au lieu de" in txt and "Prévision" in txt, "la carte du maire donne le prix réduit et la prévision")
	oui = _bouton(fen, "Accepter")
	if oui != null and not oui.disabled:
		oui.pressed.emit()
	await _attendre()
	_verifier(jeu.joueur.dealers.has(tr["district"]) and "Concession ouverte" in _textes(fen), "Accepter ouvre la concession")
	p.fermer_fenetres()

	print("Match de presse")
	var es: Dictionary = O._essai(jeu.world, jeu.joueur)
	if es.is_empty():
		es = {"type": "essai", "qui": "journaliste", "modele": jeu.joueur.active_models()[0].name, "body": "break",
				"rival": "Montclair", "rival_modele": "Montclair Break", "rival_prix": 5900.0, "prix": 6040.0,
				"note": 10.0, "note_rival": 10.4, "proba": 0.4}
	o = _offre(es)
	p._fenetre_offre(o)
	await _attendre()
	txt = _textes(fen)
	_verifier("Claire Dumont" in txt and "match" in txt and "catalogue" in txt, "la carte de la journaliste annonce le match et renvoie au catalogue")
	_verifier("Pronostic de la rédaction" in txt and "chances sur 10" in txt and D.OFFRES["essai"]["journal"] in txt and not ("Moniteur" in txt),
			"elle donne le pronostic, sous le nom du journal des données")
	non = _bouton(fen, "Décliner")
	if non != null:
		non.pressed.emit()
	await _attendre()
	_verifier("Pas de match" in _textes(fen), "décliner : pas de match")
	p.fermer_fenetres()

	print("Transfert de technologie")
	var cle := ""
	for tk in D.TECHS:
		if cle == "" and not jeu.joueur.techs.has(tk.key) and not jeu.world.patents.has(tk.key) and jeu.world.year() >= tk.year:
			cle = tk.key
	if cle != "":
		jeu.joueur.research = cle
		jeu.joueur.rd_progress[cle] = 0.0
		var tf: Dictionary = O._transfert(jeu.world, jeu.joueur)
		if tf.is_empty():          # avant 1952, l'offre n'existe pas encore : on la monte à la main
			tf = {"type": "transfert", "qui": "ingenieur", "tech": cle, "prix": round(D.TECH[cle].cost * 1.5 / 5000.0) * 5000.0, "rivaux": []}
		if not tf.is_empty():
			tf["rivaux"] = ["Adler"]
			o = _offre(tf)
			p._fenetre_offre(o)
			await _attendre()
			txt = _textes(fen)
			_verifier("Henri Delcourt" in txt and "savoir-faire" in txt and "Adler y travaille aussi" in txt, "la carte de l'ingénieur chiffre le reste et signale la course au brevet")
			non = _bouton(fen, "Décliner")
			if non != null:
				non.pressed.emit()
			await _attendre()
			_verifier("poursuivent leurs travaux" in _textes(fen), "décliner : la recherche continue")
			p.fermer_fenetres()
		else:
			_verifier(false, "pas d'offre de transfert construite")

	print("Rapport : offre à son dernier délai")
	o = _offre({"type": "pret", "qui": "banquier", "places": 50, "montant": 50 * D.CAPEX_UNIT, "taux": 0.01, "echeances": 12})
	jeu.rapports_importants = true
	p._suivant()
	await _attendre()
	_verifier(jeu.raison(jeu.dernier_rapport) == "offre" and fen.get_child_count() > 0, "le rapport s'ouvre pour l'offre au dernier délai")
	_verifier("Dernier trimestre pour répondre" in _textes(fen), "la carte du rapport annonce le dernier délai")
	oui = _bouton(fen, "Accepter")
	if oui != null:
		oui.pressed.emit()
	await _attendre()
	_verifier(jeu.joueur.prets.size() == 1 and jeu.joueur.pending_capacity == 50, "Accepter dans le rapport : prêt et agrandissement")
	p.fermer_fenetres()

	print("Sauvegarde et reprise avec une offre en attente")
	o = _offre({"type": "outillage", "qui": "directeur_usine", "gain": 0.04, "cout": 50000.0})
	_verifier(jeu.sauver(), "sauvegarde")
	jeu.repondre(int(o["id"]), false)
	p._charger()
	await _attendre()
	_verifier(jeu.offres().size() == 1 and int(jeu.offres()[0]["id"]) == int(o["id"]) and jeu.joueur.prets.size() == 1,
			"la reprise retrouve l'offre en attente et le prêt")
	_verifier(_etudier() != null, "et le panneau la montre")
	jeu.repondre(int(o["id"]), false)

	print("Décision ▶|")
	p.fermer_fenetres()
	var t0: int = jeu.world.t
	p._jusqua_decision()
	await _attendre()
	var joues: int = jeu.world.t - t0
	var arret: bool = fen.get_child_count() > 0
	_verifier(joues >= 1 and joues <= 12 and (arret or joues == 12 or jeu.finie()),
			"%d trimestre(s) joué(s), %s" % [joues, ("arrêt : " + jeu.raison(jeu.dernier_rapport)) if arret else "sans décision en trois ans"])
	_verifier(not arret or jeu.important(jeu.dernier_rapport), "l'arrêt vient d'un trimestre important")

	print("TOUT BON" if echecs == 0 else "%d ÉCHEC(S)" % echecs)
	quit(echecs)
