# 0.11a5 (sans affichage) : dans la rue, voitures et passants se voient. Deux minutes de ville simulées : personne ne
# marche ni ne s'arrête au milieu d'un carrefour, presque aucun passant n'est traversé, et la circulation reste fluide.
extends SceneTree

const Ville = preload("res://ville/ville.gd")
var echecs := 0


func _initialize() -> void:
	_essai.call_deferred()


func _verifier(ok: bool, quoi: String) -> void:
	print(("  ok      " if ok else "  ÉCHEC   ") + quoi)
	if not ok:
		echecs += 1


func _essai() -> void:
	var p = load("res://jeu/principal.tscn").instantiate()
	root.add_child(p)
	p.ville_vive = true
	var jeu = root.get_node("Jeu")
	root.get_node("Sons").guide = false
	for i in 5:
		await process_frame
	p.fermer_fenetres()
	jeu.nouvelle_partie("Minerva", 7)
	p._fondation_quartiers()
	var ville = p.ecrans["ville"]
	var E = load("res://moteur/moteur.gd")
	ville.choisir_terrain(E.free_lots(jeu.world, "centre")[0])
	ville.choisir_terrain(E.free_lots(jeu.world, "residentiel")[0])
	jeu.commande({"cmd": "found", "capacity": 100, "dealers": ville.choisis.duplicate(), "lots": ville.lots_choisis.duplicate()})
	ville.mode_fondation = false
	jeu.commande({"cmd": "design_model", "name": "Riviera", "body": "coupe", "engine": "6", "finish": "luxe", "price": 12660, "immediate": true})
	p.debut_partie()
	p.fermer_fenetres()
	for i in 4:
		jeu.trimestre_suivant()
	p.fermer_fenetres()
	var carte = ville.carte
	p.set_process(false)
	carte.set_process(false)
	carte.zoom = 0.5
	var circ = carte._circulation
	var pie = carte._pietons
	for allure in [1.0, 3.0]:
		carte.allure = allure
		var touches := 0
		var suivis := {}
		var contacts := 0
		var milieu := 0
		var engages := 0
		var autos := 0
		var arret := 0
		var rang0: int = circ.rangees
		var pas := int(120.0 * 30.0 / allure)
		for k in pas:
			carte._process(1.0 / 30.0)
			if k < 300:
				continue
			if k % 3 != 0:
				continue
			autos += circ.autos.size()
			for a in circ.autos:
				if a["v"] < 0.01:
					arret += 1
			for g in pie.gens:
				if g.has("zone"):
					continue
				if g.get("engage", false):
					engages += 1
				elif g["pause"] > 0.0 and _sur_chaussee(g["p"]):
					milieu += 1
				for a in circ._grille.get(Vector2i(floori(g["p"].x / 0.5), floori(g["p"].y / 0.5)), []):
					var rel: Vector2 = g["p"] - a["p"]
					if not a.has("finie") and absf(rel.dot(a["dir"])) < 0.055 and absf(rel.cross(a["dir"])) < 0.022 and a["v"] > 0.02:
						touches += 1
						var cle := "%d-%d" % [g["sp"].get_instance_id(), a["sp"].get_instance_id()]
						if not suivis.has(cle):
							suivis[cle] = true
							if OS.has_environment("DETAIL"):
								print("    contact engage=", g.get("engage", false), " attend=", g.get("attend", 0.0), " v=", snappedf(a["v"], 0.01), " devant=", snappedf(rel.dot(a["dir"]), 0.01), " cote=", snappedf(rel.cross(a["dir"]), 0.01), " dir=", a["dir"], " etapes=", g.get("etapes", []).size(), " debut=", a.get("debut", true), " s=", snappedf(a["s"], 0.1))
							contacts += 1
		print("    allure %.1f : %d voitures en moyenne, %.0f %% à l'arrêt, %.1f passants sur la chaussée, %d voitures retirées d'un bouchon" % [allure, autos * 3 / (pas - 300), 100.0 * arret / maxf(1, autos), engages * 3.0 / (pas - 300), circ.rangees - rang0])
		_verifier(milieu == 0, "allure %.1f : personne ne s'arrête sur la chaussée (%d)" % [allure, milieu])
		# le compte dépend de la cadence d'affichage : de 11 à 19 d'un passage à l'autre sur la même version (0.11a6) ;
		# 0.13a1 : il se mesure au nombre de voitures, que les voitures d'avant-guerre ont fait passer de 156 à 208
		var moyenne: float = float(autos) * 3.0 / float(pas - 300)
		_verifier(contacts <= 0.16 * moyenne, "allure %.1f : passants touchés par une voiture qui roule en deux minutes : %d pour %d voitures (633 avant la 0.11a5)" % [allure, contacts, int(moyenne)])
		_verifier(engages > 0 and circ.arrets > 0, "allure %.1f : on traverse, et des voitures cèdent" % allure)
	print("Le passage à niveau")
	carte.allure = 1.0
	var tr = carte._train
	var pn = carte._passage
	var ferme0: int = pn.fermetures
	var heurts := 0
	var attendent := 0
	var a_quai_dessus := 0
	for k in 30 * 150:
		carte._process(1.0 / 30.0)
		var dedans := false
		if tr.etat != "attente":
			var x0: float = tr.tete - tr.longueur_rame() if tr._sortant else tr.tete
			dedans = x0 - 0.02 < pn.s_voie and x0 + tr.longueur_rame() + 0.02 > pn.s_voie
		if dedans and tr.etat == "a_quai":
			a_quai_dessus += 1
		for a in circ.autos:
			var dl: Vector2 = a["p"] - pn.lieu
			if absf(dl.x) < 0.25 and absf(dl.y) < 0.09 and dedans and not a.has("finie"):
				heurts += 1
			if pn.ferme and absf(dl.x) < 0.25 and absf(dl.y) < 0.5 and a["v"] < 0.01:
				attendent += 1
	_verifier(pn.existe and pn.fermetures - ferme0 >= 2, "les barrières se baissent à chaque train (%d fois)" % (pn.fermetures - ferme0))
	_verifier(heurts == 0, "aucune voiture sur la voie quand le train passe (%d)" % heurts)
	_verifier(attendent > 0, "des voitures attendent derrière les barrières")
	_verifier(a_quai_dessus == 0, "le train à quai ne barre pas la rue")
	carte.allure = 0.0
	for k in 12:
		carte._process(1.0 / 30.0)                  # chacun finit son pas en cours (un quart de seconde)
	var v0: Array = circ.autos.map(func(a): return a["p"])
	var g0: Array = pie.gens.map(func(g): return g["p"])
	for k in 30:
		carte._process(1.0 / 30.0)
	_verifier(v0 == circ.autos.map(func(a): return a["p"]) and g0 == pie.gens.map(func(g): return g["p"]), "à l'arrêt : ni voiture ni passant ne bouge")
	p.ville_vive = false
	p.vitesse = 0
	_verifier(p.allure_ville() == 0.0, "pause : la ville s'arrête")
	p.vitesse = 1
	var a1: float = p.allure_ville()
	p.vitesse = 3
	_verifier(a1 == 1.0 and p.allure_ville() > 2.0, "vitesse rapide : la ville s'anime plus vite")
	p.vitesse = 0
	p.contemplation = true
	_verifier(p.allure_ville() == 1.0, "contempler : la ville vit, même en pause")
	print("TOUT BON" if echecs == 0 else "%d ÉCHEC(S)" % echecs)
	quit(echecs)


func _sur_chaussee(q: Vector2) -> bool:
	for u in [true, false]:
		var n := int(round((q.y if u else q.x)))
		for k in range(n - 2, n + 3):
			var c: float = Ville.noeud(Vector2i(k, k)).y if u else Ville.noeud(Vector2i(k, k)).x
			var vo := Ville.voie(u, k)
			if absf((q.y if u else q.x) - c - float(vo["decalage"])) < float(vo["chaussee"]) / 2.0 - 0.01 and float(vo["decalage"]) == 0.0:
				return true
	return false
