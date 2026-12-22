# 0.10a9 dans l'interface (sous xvfb-run) : les voitures livrées aux flottes roulent en ville à la livrée du client.
# Code de sortie : nombre d'échecs.
extends SceneTree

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
	for t in 2:
		jeu.trimestre_suivant()
		await _attendre()
		p.fermer_fenetres()
		jeu.world.offres = jeu.world.offres.filter(func(x): return x["company"] != jeu.joueur.name)
	# une commande des taxis de la ville, en partie livrée
	jeu.joueur.contrats.append({"id": 9001, "qui": "directrice", "client": "les taxis de la ville", "body": "break", "qte": 120, "livre": 90,
			"prix": 5500.0, "fin_t": jeu.world.t + 2, "modele": "Familiale", "marge": 0.0})
	jeu._noter_livraisons()
	_verifier(jeu.livraisons.has("9001") and int(jeu.livraisons["9001"]["n"]) == 90, "les livraisons sont notées")
	var fl: Array = jeu.flottes_du_quartier("centre")
	_verifier(fl.size() == 1 and fl[0][0].name == "Familiale" and "Taxi de la ville" in fl[0][3], "les taxis roulent au centre (%s)" % str(fl.map(func(x): return x[3])))
	_verifier(jeu.flottes_du_quartier("ouvrier").is_empty(), "… pas dans le quartier ouvrier")
	var carte = ecran.carte
	carte.densite["centre"] = 60
	for i in 900:
		carte._process(0.1)
	var taxis := 0
	for a in carte._circulation.autos:
		var sp: Sprite2D = a["sp"]
		if sp.has_meta("livree") and sp.material != null and String(sp.get_meta("fiche")).begins_with("Taxi de la ville"):
			taxis += 1
	_verifier(taxis > 0, "%d taxis en ville, à leur livrée" % taxis)
	# la commande finie et retirée, les taxis restent
	jeu.joueur.contrats.clear()
	jeu._noter_livraisons()
	_verifier(jeu.flottes_du_quartier("centre").size() == 1, "le contrat fini, les taxis roulent toujours")
	var chemin: String = "user://test_livraisons.json"
	jeu._sauver_dans(chemin)
	jeu.livraisons = {}
	jeu.charger(chemin)
	_verifier(jeu.livraisons.has("9001"), "les flottes livrées passent la sauvegarde")

	# la personnalité de la marque
	var traits: Array = jeu.personnalite(jeu.joueur)
	_verifier(traits.size() == 7 and traits.all(func(t): return float(t[1]) >= 0.0 and float(t[1]) <= 100.0), "sept traits de 0 à 100 (%s)" % str(traits))
	p.aller("publicite")               # 0.10a18 : onglet « Publicité et image »
	await _attendre(3)
	var txt := ""
	for l in p.ecrans["publicite"].find_children("*", "RichTextLabel", true, false):
		txt += l.get_parsed_text() + "\n"
	_verifier("La marque passe pour" in txt, "la fenêtre Concessions dit pour quoi passe la marque")
	p.aller("ville")

	print("TOUT BON" if echecs == 0 else "%d ÉCHEC(S)" % echecs)
	quit(echecs)
