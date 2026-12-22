# 0.10a8 dans l'interface (sous xvfb-run) : le musée automobile, commun à toutes les parties (jeu/profil.gd).
# Code de sortie : nombre d'échecs.
extends SceneTree

const E = preload("res://moteur/moteur.gd")
const Profil = preload("res://jeu/profil.gd")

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


func _essai() -> void:
	p = load("res://jeu/principal.tscn").instantiate()
	root.add_child(p)
	p.ville_vive = true
	jeu = root.get_node("Jeu")
	root.get_node("Sons").guide = false
	await _attendre(30)
	# une ancienne marque, déjà au musée
	var f := FileAccess.open(Profil.FICHIER, FileAccess.WRITE)
	f.store_string(JSON.stringify({"parties": {"armand_3": {"nom": "Armand", "couleur": "a8362c", "peinture": "8f2a22", "date": "T4 1956",
			"t": 27, "statut": "faillite", "valeur": 0.0, "valeur_max": 9100000.0, "vendues": 21000,
			"modeles": [{"nom": "Comète", "corps": "coupe", "ligne": "b", "annee": 1951, "vendues": 6000, "prix": 9000, "retire": false}],
			"unes": [{"date": "Avril 1953", "titre": "ARMAND REMPORTE LE RALLYE DES COLS"}], "quand": "2026-12-01T10:00:00"}}}))
	f.close()
	p.fermer_fenetres()
	p.musee()
	await _attendre(3)
	var txt := _textes(p.calque_fenetres)
	_verifier("Musée automobile" in txt and "Armand" in txt and "Comète" in txt and "RALLYE DES COLS" in txt and "faillite au T4 1956" in txt,
			"le musée ouvert depuis l'écran titre montre l'ancienne marque, sa voiture et sa une")
	p._ecran_titre()
	await _attendre(3)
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
	for t in 4:
		jeu.trimestre_suivant()
		await _attendre()
		p.fermer_fenetres()
		jeu.world.offres = jeu.world.offres.filter(func(x): return x["company"] != jeu.joueur.name)
	var ps: Array = Profil.parties()
	_verifier(ps.size() == 2 and ps[0]["nom"] == "Minerva" and ps[0]["statut"] == "en cours" and ps[0]["modeles"][0]["nom"] == "Familiale",
			"la partie en cours entre au musée à chaque trimestre (%d marques)" % ps.size())
	var rec: Array = Profil.records()
	_verifier(rec[0][2] == "Armand" and rec[1][2] == "Armand", "les records gardent la meilleure marque (%s)" % str(rec))
	# ce que l'histoire retient d'un modèle
	var m = jeu.joueur.models[0]
	m.sold_total = 9000
	jeu.world.journal.append([jeu.world.date(), "Rallye des Cols : la %s remporte sa classe ! Notoriété +3 points, réputation +2." % m.name])
	var ets: Array = jeu.etiquettes_modele(jeu.joueur, m).map(func(x): return x[0])
	_verifier("Le succès de l'époque" in ets and "Icône sportive" in ets, "étiquettes du modèle : %s" % str(ets))
	p.aller("catalogue")
	await _attendre(3)
	_verifier("Le succès de l'époque" in _textes(p.ecrans["catalogue"]), "le catalogue les affiche")
	p.aller("ville")
	jeu.sauver_auto()
	_verifier("Icône sportive" in Profil.parties()[0]["modeles"][0]["etiquettes"], "le musée les garde")
	p.objet_bureau("trophees")
	await _attendre(3)
	_verifier("Votre vitrine" in _textes(p.calque_fenetres), "les trophées du bureau ouvrent la vitrine (0.10a24), d'où l'on va au musée")
	p.fermer_fenetres()
	p.musee()
	await _attendre(3)
	txt = _textes(p.calque_fenetres)
	_verifier("Musée automobile" in txt and "Minerva" in txt and "Armand" in txt and "en cours, au" in txt, "la vitrine des trophées du bureau ouvre le musée, avec les deux marques")
	p.fermer_fenetres()

	print("TOUT BON" if echecs == 0 else "%d ÉCHEC(S)" % echecs)
	quit(echecs)
