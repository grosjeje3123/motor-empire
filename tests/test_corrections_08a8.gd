# Non-régression des défauts relevés par les audits de la 0.8a7 (GPT et Claude Fable, 18 décembre 2026) :
# match de presse et prix, transfert payé puis recherche suspendue, prix d'une flotte transmise (A → B → C, avec une
# sauvegarde entre deux refus), successeur lancé pendant une commande, offres de fin de partie, grève (stock bloqué,
# estimation de la carte), outillage lié à la capacité, modèles homonymes, sauvegardes incomplètes, écriture sans
# risque, flux de trésorerie des prêts, tirage du client d'une flotte.
# Code de sortie 1 en cas d'échec. Lancer avec un dossier de données isolé (voir tests/lancer_tests.sh).
extends SceneTree

const D = preload("res://moteur/D.gd")
const T = preload("res://moteur/types.gd")
const E = preload("res://moteur/moteur.gd")
const IA = preload("res://moteur/ia.gd")
const C = preload("res://moteur/commandes.gd")
const O = preload("res://moteur/offres.gd")
const SV = preload("res://moteur/sauvegarde.gd")

var echecs := 0


func _verifier(cond: bool, quoi: String) -> void:
	print(("  ok      " if cond else "  ÉCHEC   ") + quoi)
	if not cond:
		echecs += 1


## Partie 0.8 : Minerva fondée avec un break, n trimestres joués sans offre pour le joueur.
func _monde(n: int = 6, graine: int = 5, regles: String = "0.8") -> Array:
	var w := IA.new_world(graine, false, null, true, 1960, true, regles)
	var j := T.Company.new("Minerva", false)
	w.companies.insert(0, j)
	C.execute(w, j, {"cmd": "found", "capacity": 200, "dealers": ["residentiel", "bourgeois"]})
	C.execute(w, j, {"cmd": "design_model", "name": "Familiale", "body": "break", "engine": "4s", "finish": "eco", "price": 6040, "immediate": true})
	for i in n:
		_avancer(w, j)
	return [w, j]


func _avancer(w: T.World, j: T.Company) -> void:
	C.advance(w)
	w.offres = w.offres.filter(func(x): return x["company"] != j.name)


func _offre(w: T.World, c: T.Company, o: Dictionary) -> Dictionary:
	w.offre_seq += 1
	o["id"] = w.offre_seq
	o["company"] = c.name
	o["t"] = w.t
	o["expire"] = w.t + 1
	w.offres.append(o)
	return o


func _recharger(w: T.World) -> T.World:
	return SV.world_from_dict(JSON.parse_string(JSON.stringify(SV.world_to_dict(w, {"joueur": 0}))))[0]


func _initialize() -> void:
	D.charger()
	_match()
	_transfert()
	_flotte_transmise()
	_successeur()
	_fin_de_partie()
	_greve()
	_outillage()
	_chantier()
	_audit_08a9()
	_homonymes()
	_sauvegarde()
	_compteurs()
	print("TOUT BON" if echecs == 0 else "%d ÉCHEC(S)" % echecs)
	quit(0 if echecs == 0 else 1)


func _match() -> void:
	print("Match de presse : un prix changé après l'offre ne change rien")
	var es := {}
	var qui: T.Company = null
	var w: T.World = null
	for essai in [[24, 5], [24, 21], [32, 9]]:
		w = _monde(essai[0], essai[1])[0]
		for c in w.companies:
			if es.is_empty():
				es = O._essai(w, c)
				qui = c
		if not es.is_empty():
			break
	_verifier(not es.is_empty(), "une offre de match existe (%s)" % (qui.name if qui else "?"))
	if es.is_empty():
		return
	var m = O._modele(qui, es["modele"])
	_verifier(absf(es["prix"] - m.price) < 0.01 and es.has("note") and es.has("note_rival"), "l'offre garde les deux notes et les deux prix du trimestre écoulé")
	_offre(w, qui, es)
	var proba: float = O.chiffres(w, qui, es)["proba"]
	var prix0: float = m.price
	m.price = 0.5 * prix0
	var proba_bradee: float = O.chiffres(w, qui, es)["proba"]
	var attendu := RandomNumberGenerator.new()
	attendu.seed = hash([w.seed, int(es["id"]), qui.name, "essai"])
	var gagne_attendu: bool = attendu.randf() < proba
	var rep0 := qui.reputation
	O.accepter(w, qui, es["id"])
	m.price = prix0
	_verifier(absf(proba - proba_bradee) < 1e-9 and es["gagne"] == gagne_attendu and absf(qui.reputation - rep0) == 5.0,
			"voiture bradée de moitié le temps d'accepter : même pronostic (%d %%), même verdict (%s)" % [int(round(100 * proba)), "gagné" if es["gagne"] else "perdu"])
	# le pronostic dit vrai : sur 2 000 offres à 70 %, environ 70 % de victoires
	var gagnes := 0
	for id in 2000:
		var r := RandomNumberGenerator.new()
		r.seed = hash([w.seed, id, qui.name, "essai"])
		if r.randf() < 0.7:
			gagnes += 1
	_verifier(gagnes > 1320 and gagnes < 1480, "pronostic à 70 %% : %d victoires sur 2 000 tirages" % gagnes)
	_verifier(O.pronostic(0.7) == "favori" and O.pronostic(0.5) == "serré" and O.pronostic(0.3) == "outsider", "favori, serré, outsider")


func _transfert() -> void:
	print("Transfert de technologie payé, puis recherche suspendue")
	var m := _monde(9, 5)
	var w: T.World = m[0]
	var j: T.Company = m[1]
	var cle := ""
	for tk in D.TECHS:
		if cle == "" and not j.techs.has(tk.key) and not w.patents.has(tk.key) and w.year() >= tk.year and E.tech_terms(w, j, tk.key)[0]:
			cle = tk.key
	j.research = cle
	j.rd_progress[cle] = 0.0
	var tf := O._transfert(w, j)
	_verifier(not tf.is_empty(), "offre de transfert (%s)" % (O.resume(tf) if not tf.is_empty() else "rien"))
	if tf.is_empty():
		return
	_offre(w, j, tf)
	var r := C.execute(w, j, {"cmd": "offer_accept", "offer": tf["id"]})
	C.execute(w, j, {"cmd": "set_research", "tech": null})
	_verifier(r["ok"] and j.techs.has(cle) and w.patents.has(cle) and w.patents[cle]["holder"] == j,
			"acquise et brevetée dès l'acceptation, même si la recherche est suspendue ensuite")
	_avancer(w, j)
	var paye1: float = j.last.get("transfert", 0.0)
	_avancer(w, j)
	_verifier(absf(paye1 - tf["prix"]) < 0.01 and j.last.get("transfert", 0.0) == 0.0 and j.techs.has(cle), "facturée une seule fois (%.0f €)" % paye1)
	var w2 := _recharger(w)
	_verifier(w2.companies[0].techs.has(cle) and w2.patents[cle]["holder"] == w2.companies[0], "technologie et brevet gardés par la sauvegarde")
	# une autre recherche peut être lancée aussitôt
	var autre := ""
	for tk in D.TECHS:
		if autre == "" and tk.key != cle and not j.techs.has(tk.key) and w.year() + 1 >= tk.year and E.tech_terms(w, j, tk.key)[0]:
			autre = tk.key
	if autre != "":
		_verifier(C.execute(w, j, {"cmd": "set_research", "tech": autre})["ok"], "un autre programme peut être lancé (%s)" % autre)


func _flotte_transmise() -> void:
	print("Flotte transmise A → B → C : le prix ne dépasse jamais celui de la commande d'origine")
	var m := _monde(8, 21)
	var w: T.World = m[0]
	var j: T.Company = m[1]
	var a: T.Company = w.companies[1]
	var b: T.Company = w.companies[2]
	for ia in [a, b]:          # chaque concurrent reçoit un break, vendu depuis ce trimestre
		ia.cash += 2000000.0
		E.order_model(w, ia, ia.name + " Break T", E.make_spec("break", "4s", "eco", [], ia.passive_techs()), 9000.0, true, null)
		ia.spend = {}
		ia.contrats.clear()
	w.offres.clear()
	var fam: T.Model = j.active_models()[0]
	fam.last["sold"] = 999          # le joueur est le premier repreneur
	var prix0: float = fam.price
	fam.price = 30000.0             # tarif gonflé au moment où le concurrent décline
	var o := _offre(w, a, {"type": "flotte", "qui": "directrice", "client": "une entreprise de la région", "body": "break", "qte": 60,
			"prix": 4500.0, "prix_ref": 4500.0, "delai": 3, "remise": 0.86})
	O.refuser(w, a, o["id"])
	var chez_joueur: Array = O.pendantes(w, j)
	_verifier(chez_joueur.size() == 1 and chez_joueur[0]["prix"] <= 4500.0 and (chez_joueur[0]["de"] as Array) == [a.name],
			"tarif du repreneur gonflé à 30 000 € : la commande lui arrive à %.0f € pièce, pas à %.0f €" % [
			chez_joueur[0]["prix"] if chez_joueur.size() else -1.0, D.rnd10(30000.0 * (1 - D.SALES_RATE) * 0.86)])
	fam.price = prix0
	# sauvegarde entre deux refus : la chaîne continue à l'identique
	var w2 := _recharger(w)
	var j2: T.Company = w2.companies[0]
	var o2: Dictionary = O.pendantes(w2, j2)[0]
	O.refuser(w2, j2, o2["id"])
	var chez_b: Array = O.pendantes(w2, w2.companies[2])
	var prix_b: float = minf(4500.0, D.rnd10(9000.0 * (1 - D.SALES_RATE) * 0.86))
	_verifier(chez_b.size() == 1 and absf(chez_b[0]["prix"] - prix_b) < 0.01 and (chez_b[0]["de"] as Array) == [a.name, j.name]
			and absf(chez_b[0]["prix_ref"] - 4500.0) < 0.01,
			"après une sauvegarde, refusée par le joueur : elle va au troisième à %.0f € (plafond gardé), chacun ne la voit qu'une fois" % (chez_b[0]["prix"] if chez_b.size() else -1.0))
	if chez_b.size() == 1:
		var avant: int = w2.offres.size()
		O.refuser(w2, w2.companies[2], chez_b[0]["id"])
		_verifier(w2.offres.size() == avant - 1, "refusée par le troisième : elle s'arrête là")


func _successeur() -> void:
	print("Flotte : un successeur lancé pendant la commande")
	var m := _monde(4, 5)
	var w: T.World = m[0]
	var j: T.Company = m[1]
	j.cash += 3000000.0
	var r := {}
	for moteur in ["6", "4l", "4s"]:
		r = C.execute(w, j, {"cmd": "design_model", "name": "Grande Familiale", "body": "break", "engine": moteur, "finish": "luxe", "price": 13000})
		if r["ok"]:
			break
	_verifier(r.get("ok", false), "successeur commandé (%s)" % r.get("message", ""))
	var garde := 0
	while not j.in_dev().is_empty() and j.in_dev()[0].dev_left > 1 and garde < 20:
		garde += 1
		_avancer(w, j)
	j.contrats.clear()
	var o := _offre(w, j, {"type": "flotte", "qui": "directrice", "client": "une entreprise de la région", "body": "break", "qte": 60,
			"prix": 4600.0, "prix_ref": 4600.0, "delai": 3, "remise": 0.87})
	var ch := O.chiffres(w, j, o)
	_verifier(ch.get("successeur", "") == "Grande Familiale" and ch["n_successeur"] == 40 and ch["marge_successeur"] < ch["marge"]
			and absf(ch["total"] - (20 * ch["marge"] + 40 * ch["marge_successeur"])) < 0.01,
			"la carte compte les 40 voitures que livrera le successeur (%.0f € pièce au lieu de %.0f €) : %.0f € sur la commande" % [
			ch.get("marge_successeur", 0.0), ch["marge"], ch["total"]])
	C.execute(w, j, {"cmd": "offer_accept", "offer": o["id"]})
	var reel := 0.0
	var releve := false
	var bilan := false
	for q in 3:
		w.news.clear()
		_avancer(w, j)
		reel += j.last.get("fleet_rev", 0.0) - j.last.get("fleet_cogs", 0.0) - j.last.get("fleet_warranty", 0.0)
		for n in w.news:
			if "prend la relève" in String(n):
				releve = true
			if String(n).begins_with("Commande de flotte honorée") and "Marge réalisée" in String(n):
				bilan = true
	_verifier(releve, "le joueur est prévenu quand le successeur prend la relève")
	_verifier(signf(reel) == signf(ch["total"]) and absf(reel - ch["total"]) <= 0.25 * absf(ch["total"]) + 10000.0,
			"marge réalisée %.0f € pour %.0f € annoncés" % [reel, ch["total"]])
	_verifier(bilan, "la marge réalisée est annoncée à la fin de la commande")


func _fin_de_partie() -> void:
	print("Fin de partie : pas d'offre sans délai ni d'investissement inutile")
	var tardives := 0
	var inutiles := 0
	var restantes := 0
	var vues := {}
	for g in 6:
		var w := IA.new_world(300 + g, false, ["Généraliste", "Populaire", "Innovant"][g % 3], false, 1960, true, "0.8", 1.0, 0.93)
		while w.t < w.end_t:
			C.advance(w)
			for o in w.offres:
				var cle := "%d/%d" % [g, int(o["id"])]
				if vues.has(cle):
					continue
				vues[cle] = true
				if int(o["t"]) > w.end_t - 2:
					tardives += 1
				if o["type"] in ["pret", "outillage", "terrain", "transfert"] and not o.has("de") and int(o["t"]) + 4 >= w.end_t:
					inutiles += 1
		restantes += w.offres.size()
	_verifier(vues.size() > 40 and tardives == 0, "%d offres en 6 parties, aucune née au dernier trimestre" % vues.size())
	_verifier(inutiles == 0, "aucun prêt, outillage, terrain ni transfert proposé dans la dernière année")
	_verifier(restantes == 0, "aucune offre ne reste ouverte à la clôture")


func _greve() -> void:
	print("Grève : stock bloqué, puis rendu ; perte annoncée proche de la perte réelle")
	var carte := 0.0
	var reel := 0.0
	var cas := 0
	var conserve := true
	for strat in ["Généraliste", "Populaire", "Innovant"]:
		for g in 2:
			var w := IA.new_world(2000 + 11 * g, false, strat, false, 1960, true, "0.7", 1.0, 0.93)   # 0.7 : aucune offre ne trouble la mesure
			for cible in [16, 28]:
				while w.t < cible:
					C.advance(w)
				var j: T.Company = w.companies[0]
				if j.last.get("util", 0.0) < 0.8 or j.bankrupt:
					continue
				var ch := O.chiffres(w, j, {"type": "revendication", "qui": "delegue", "prime": 0.0})
				var doc := JSON.stringify(SV.world_to_dict(w, {}))
				var w1: T.World = SV.world_from_dict(JSON.parse_string(doc))[0]
				var w2: T.World = SV.world_from_dict(JSON.parse_string(doc))[0]
				var j2: T.Company = w2.companies[0]
				j2.greve_t = w2.t
				var avant := 0
				for x in j2.models:
					avant += x.stock
				C.advance(w1)
				C.advance(w2)
				var apres := 0
				var mouvements := 0
				for x in j2.models:
					apres += x.stock
					if not x.retired or x.last.has("prod"):
						mouvements += int(x.last.get("prod", 0)) - int(x.last.get("sold", 0)) - int(x.last.get("flotte", 0))
				if j2.active_models().size() == j.active_models().size() and apres != avant + mouvements:
					conserve = false
				cas += 1
				carte += ch["perte"]
				reel += w1.companies[0].last.get("pretax", 0.0) - j2.last.get("pretax", 0.0)
	_verifier(cas >= 4, "%d situations d'usine chargée" % cas)
	_verifier(conserve, "aucune voiture ne disparaît : le stock bloqué revient après les ventes")
	_verifier(cas > 0 and reel > 0 and carte / reel > 0.5 and carte / reel < 2.0,
			"perte annoncée %.0f k€, perte réelle %.0f k€ en moyenne (rapport %.2f)" % [carte / maxi(1, cas) / 1e3, reel / maxi(1, cas) / 1e3, carte / reel if reel != 0 else 0.0])


func _outillage() -> void:
	print("Outillage : le gain ne vaut que pour les places modernisées")
	var m := _monde(6, 5)
	var w: T.World = m[0]
	var j: T.Company = m[1]
	var fam: T.Model = j.active_models()[0]
	j.cash += 2000000.0
	_verifier(j.outillage_eff() == 1.0, "sans modernisation, le coût de revient n'est pas touché")
	var cout0 := E.unit_cost(fam.spec, j, w, fam.cum_prod)
	j.last["util"] = 0.95
	j.offres_mem["util_1"] = 0.95
	var o := O._outillage(w, j)
	_verifier(o.get("type", "") == "outillage" and not o.get("extension", false), "modernisation proposée")
	_offre(w, j, o)
	O.accepter(w, j, o["id"])
	_verifier(absf(E.unit_cost(fam.spec, j, w, fam.cum_prod) - 0.96 * cout0) < 0.01 and j.outillage_cap == 200, "acceptée : −4 % sur les 200 places")
	j.capacity += 100
	var dilue: float = 1.0 - 0.04 * 200.0 / 300.0
	_verifier(absf(j.outillage_eff() - dilue) < 1e-9, "usine portée à 300 places : le gain se dilue (−%.1f %%)" % (100 * (1 - j.outillage_eff())))
	o = O._outillage(w, j)
	_verifier(o.get("extension", false) and int(o["places"]) == 100, "le directeur propose d'équiper les 100 places ajoutées (%s)" % (O.resume(o) if not o.is_empty() else "rien"))
	if not o.is_empty():
		_offre(w, j, o)
		var ch := O.chiffres(w, j, o)
		var v0 := j.value()
		O.accepter(w, j, o["id"])
		_verifier(ch["baisse"] > 0.01 and absf(j.outillage_eff() - 0.96) < 1e-9 and j.outillage_n == 1 and absf(j.value() - v0) < 0.01,
				"extension acceptée : retour à −4 %, sans nouvelle modernisation, valeur inchangée")
	var w2 := _recharger(w)
	_verifier(w2.companies[0].outillage_cap == j.outillage_cap, "la couverture est gardée par la sauvegarde")


func _chantier() -> void:
	print("Chantier d'outillage (0.8a9) : un quart de l'usine immobilisé le trimestre de l'acceptation ; perte annoncée proche de la perte réelle")
	var carte := 0.0
	var reel := 0.0
	var cas := 0
	var plafond := true
	var garde := true
	for strat in ["Généraliste", "Populaire", "Innovant"]:
		for g in 2:
			var w := IA.new_world(2100 + 13 * g, false, strat, false, 1960, true, "0.7", 1.0, 0.93)   # 0.7 : aucune offre ne trouble la mesure
			for cible in [16, 28]:
				while w.t < cible:
					C.advance(w)
				var j: T.Company = w.companies[0]
				if j.last.get("util", 0.0) < 0.85 or j.bankrupt:
					continue
				var doc := JSON.stringify(SV.world_to_dict(w, {}))
				var w1: T.World = SV.world_from_dict(JSON.parse_string(doc))[0]
				var w2: T.World = SV.world_from_dict(JSON.parse_string(doc))[0]
				var j2: T.Company = w2.companies[0]
				var o := {"type": "outillage", "qui": "directeur_usine", "gain": 0.0, "cout": 0.0}   # gain nul : seul le chantier compte
				var ch := O.chiffres(w2, j2, o)
				_offre(w2, j2, o)
				w2.regles = "0.8"
				O.accepter(w2, j2, o["id"])
				w2.regles = "0.7"
				var w3: T.World = SV.world_from_dict(JSON.parse_string(JSON.stringify(SV.world_to_dict(w2, {}))))[0]
				garde = garde and w3.companies[0].chantier_t == w2.t and absf(w3.companies[0].chantier_part - 0.25) < 1e-9
				C.advance(w1)
				C.advance(w2)
				var fait := 0
				for x in j2.models:
					fait += int(x.last.get("prod", 0))
				if fait > int(int(j2.capacity * w2.strike) * 0.75):
					plafond = false
				cas += 1
				carte += ch["perte"]
				reel += w1.companies[0].last.get("pretax", 0.0) - j2.last.get("pretax", 0.0)
	var m := _monde(6, 5)
	var wm: T.World = m[0]
	var jm: T.Company = m[1]
	var cash0: float = jm.cash
	var book0: float = jm.factory_book
	var om := _offre(wm, jm, {"type": "outillage", "qui": "directeur_usine", "gain": 0.04, "cout": 100000.0})
	O.accepter(wm, jm, om["id"])
	_avancer(wm, jm)
	_verifier(absf(jm.last.get("outillage", 0.0) - 100000.0) < 0.01 and absf(jm.factory_book - book0 * (1.0 - D.DEPREC_RATE)) < 0.01,
			"la modernisation est une dépense du trimestre (%.0f €), pas une valeur d'usine (trésorerie %.0f → %.0f)" % [jm.last.get("outillage", 0.0), cash0, jm.cash])
	_verifier(cas >= 4, "%d situations d'usine chargée" % cas)
	_verifier(plafond, "la production du trimestre du chantier ne dépasse pas 75 % de la capacité")
	_verifier(garde, "le chantier est gardé par la sauvegarde")
	_verifier(cas > 0 and reel > 0 and carte / reel > 0.6 and carte / reel < 1.8,
			"perte annoncée %.0f k€, perte réelle %.0f k€ en moyenne (rapport %.2f)" % [carte / maxi(1, cas) / 1e3, reel / maxi(1, cas) / 1e3, carte / reel if reel != 0 else 0.0])


## Défauts relevés par l'audit de GPT sur l'APK 0.8a9 (scripts usine9, controle9, flotte8).
func _audit_08a9() -> void:
	print("Audit 0.8a9 : devis d'outillage périmé, grève après la fin, ventes aux flottes, offres sauvegardées")
	# devis à 200 places, usine portée à 400 avant l'acceptation (usine9)
	var w := T.World.new(41, true, 1960)
	for nom in ["Minerva", "Rival"]:
		var c := T.Company.new(nom, false)
		w.companies.append(c)
		C.execute(w, c, {"cmd": "found", "capacity": 200, "dealers": ["residentiel", "bourgeois"]})
		C.execute(w, c, {"cmd": "design_model", "name": "Familiale", "body": "break", "engine": "4s", "finish": "eco",
				"price": 6040 if nom == "Minerva" else 5540, "immediate": true})
	C.advance(w)
	w.offres.clear()
	var p: T.Company = w.companies[0]
	p.last["util"] = 1.0
	p.offres_mem["util_1"] = 1.0
	var o := _offre(w, p, O._outillage(w, p))
	_verifier(int(o.get("places", 0)) == 200, "le devis retient les 200 places comptées (%s)" % O.resume(o))
	for i in 2:
		C.execute(w, p, {"cmd": "change_capacity", "delta": 100})
	C.advance(w)
	var w2 := _recharger(w)
	var o2: Dictionary = w2.offres.filter(func(x): return x["id"] == o["id"])[0] if w2.offres.any(func(x): return x["id"] == o["id"]) else {}
	_verifier(int(o2.get("places", 0)) == 200, "le périmètre du devis survit à la sauvegarde")
	var ch := O.chiffres(w, p, o)
	_verifier(int(ch.get("places", 0)) == 200 and absf(ch["baisse"] - 0.02) < 1e-9,
			"usine à %d places : la carte annonce 200 places équipées et −%.1f %% sur l'ensemble" % [p.capacity, 100 * ch.get("baisse", 0.0)])
	var r := C.execute(w, p, {"cmd": "offer_accept", "offer": o["id"]})
	_verifier(r["ok"] and p.outillage_cap == 200 and absf(p.spend.get("outillage", 0.0) - 240000.0) < 0.01
			and absf(p.outillage_eff() - (1.0 - 0.04 * 0.5)) < 1e-9,
			"accepté : 240 000 € pour 200 places, pas 400 (couverture %d, coût relatif %.3f)" % [p.outillage_cap, p.outillage_eff()])
	_verifier(not C.execute(w, p, {"cmd": "offer_accept", "offer": o["id"]})["ok"], "double acceptation refusée")
	# audit de la 0.8a12 : la confirmation annonçait −4 % quand le moteur appliquait −2 %
	_verifier("-2 %" in r["message"] and "200 des 400 places" in r["message"] and not ("-4 %" in r["message"]),
			"la confirmation dit la baisse réelle et les places couvertes (« %s »)" % r["message"])
	# ancien devis, sans « places » : repris, il s'arrête à la capacité de l'usine à ce moment-là
	var wv := T.World.new(41, true, 1960)
	for nom in ["Minerva", "Rival"]:
		var cv := T.Company.new(nom, false)
		wv.companies.append(cv)
		C.execute(wv, cv, {"cmd": "found", "capacity": 200, "dealers": ["residentiel", "bourgeois"]})
		C.execute(wv, cv, {"cmd": "design_model", "name": "Familiale", "body": "break", "engine": "4s", "finish": "eco", "price": 6040, "immediate": true})
	C.advance(wv)
	wv.offres.clear()
	var pv: T.Company = wv.companies[0]
	var vieux := _offre(wv, pv, {"type": "outillage", "qui": "directeur_usine", "gain": 0.04, "cout": 240000.0})
	var wv2 := _recharger(wv)
	var vieux2: Dictionary = wv2.offres.filter(func(x): return x["id"] == vieux["id"])[0]
	_verifier(int(vieux2.get("places", 0)) == 200, "ancien devis sans périmètre : repris avec les 200 places de l'usine d'alors")
	var pv2: T.Company = wv2.companies[0]
	pv2.cash += 2000000.0
	for i in 2:
		C.execute(wv2, pv2, {"cmd": "change_capacity", "delta": 100})
	wv2.offres[wv2.offres.find(vieux2)]["expire"] = wv2.t + 3
	C.advance(wv2)
	var rv := C.execute(wv2, pv2, {"cmd": "offer_accept", "offer": vieux["id"]})
	_verifier(rv["ok"] and pv2.outillage_cap == 200 and pv2.capacity == 400, "… et l'usine agrandie ensuite n'est modernisée que sur ces 200 places (%s)" % rv.get("message", ""))
	# offre de match de presse sans le personnage ni le prix adverse : la carte les lit, la sauvegarde les exige
	var doc_e: Dictionary = SV.world_to_dict(w, {}).duplicate(true)
	doc_e["monde"]["offres"] = [{"id": 91, "type": "essai", "company": "Minerva", "expire": 9, "body": "break", "modele": "Familiale", "rival": "Rival", "rival_modele": "Familiale"}]
	_verifier(SV._defaut(doc_e) != "", "sauvegarde refusée : match de presse sans « qui » ni « rival_prix » (%s)" % SV._defaut(doc_e))
	p.last["util"] = 1.0
	var ext := O._outillage(w, p)
	_verifier(ext.get("extension", false) and int(ext["places"]) == 200, "le directeur propose ensuite d'équiper les 200 autres places (%s)" % (O.resume(ext) if not ext.is_empty() else "rien"))
	# devis à 200 places, usine ramenée à 150 : on n'équipe que ce qui existe
	var m := _monde(6, 5)
	var w3: T.World = m[0]
	var j3: T.Company = m[1]
	j3.cash += 2000000.0
	j3.last["util"] = 0.95
	j3.offres_mem["util_1"] = 0.95
	var o3 := _offre(w3, j3, O._outillage(w3, j3))
	C.execute(w3, j3, {"cmd": "change_capacity", "delta": -50})
	O.accepter(w3, j3, o3["id"])
	_verifier(j3.outillage_cap == j3.capacity and j3.capacity == 150, "usine réduite à 150 places avant l'acceptation : 150 places équipées")

	# revendication au T3 1960 : sans réponse, la grève tomberait après la fin ; elle n'est plus proposée (controle9)
	var w4 := T.World.new(41, true, 1960)
	for nom in ["Minerva", "Rival"]:
		var c := T.Company.new(nom, false)
		w4.companies.append(c)
		C.execute(w4, c, {"cmd": "found", "capacity": 200, "dealers": ["residentiel", "bourgeois"]})
		C.execute(w4, c, {"cmd": "design_model", "name": "Familiale", "body": "break", "engine": "4s", "finish": "eco",
				"price": 6040 if nom == "Minerva" else 5540, "immediate": true})
	C.advance(w4)
	var p4: T.Company = w4.companies[0]
	p4.last["util"] = 1.0
	p4.profit_hist = [100000.0, 100000.0, 100000.0, 100000.0]
	var tardives := 0
	var avant := 0
	for t_test in [40, 41, 42]:
		w4.t = t_test
		for i in 200:
			w4.seed = i
			w4.offres.clear()
			p4.offres_mem = {}
			p4.greve_t = -1
			O.fin_de_trimestre(w4)
			var a := O.pendantes(w4, p4)
			if a.size() > 0 and a[0]["type"] == "revendication":
				if t_test == 42:
					tardives += 1
				else:
					avant += 1
	_verifier(tardives == 0 and avant > 0, "revendications au T1-T2 1960 : %d sur 400 tirages ; au T3 1960 : %d" % [avant, tardives])

	# ventes aux flottes comptées par le moteur, même par un modèle retiré depuis (flotte8)
	var m5 := _monde(6, 5)
	var w5: T.World = m5[0]
	var j5: T.Company = m5[1]
	var fam: T.Model = j5.active_models()[0]
	j5.contrats.append({"id": 999, "qui": "maire", "client": "la commune", "body": "break", "qte": 60, "prix": 5000.0, "livre": 0,
			"fin_t": w5.t + 2, "modele": fam.name, "marge": 0.0})
	_avancer(w5, j5)
	var flotte := 0
	for x in j5.models:
		flotte += int(x.last.get("flotte", 0))
	_verifier(flotte > 0 and int(j5.last.get("fleet_units", -1)) == flotte,
			"le moteur compte %d voitures livrées aux flottes ce trimestre (fleet_units = %d)" % [flotte, int(j5.last.get("fleet_units", -1))])

	# offres sauvegardées : un champ indispensable manquant est refusé avant la reconstruction (controle9)
	var m6 := _monde(6, 5)
	var w6: T.World = m6[0]
	var j6: T.Company = m6[1]
	_offre(w6, j6, {"type": "essai", "qui": "journaliste", "modele": "Familiale", "body": "break", "prix": 6040.0,
			"rival": "Montclair", "rival_modele": "Montclair Break", "rival_prix": 5900.0, "proba": 0.4})
	var doc: Dictionary = JSON.parse_string(JSON.stringify(SV.world_to_dict(w6, {"joueur": 0})))
	_verifier(SV.world_from_dict(doc)[0] != null, "une offre de presse complète se recharge")
	doc["monde"]["offres"][0].erase("rival")
	var rr := SV.world_from_dict(doc)
	_verifier(rr[0] == null and "rival" in String(rr[1]), "sans « rival », la sauvegarde est refusée (%s)" % rr[1])


func _homonymes() -> void:
	print("Deux voitures ne peuvent pas porter le même nom")
	var m := _monde(4, 5)
	var j: T.Company = m[1]
	j.cash += 2000000.0
	var r := C.execute(m[0], j, {"cmd": "design_model", "name": "Familiale", "body": "berline", "engine": "4s", "finish": "eco", "price": 6000})
	_verifier(not r["ok"] and "déjà une voiture" in r["message"], "règles 0.8 : refusé (%s)" % r["message"])
	r = C.execute(m[0], j, {"cmd": "design_model", "name": "Routière", "body": "berline", "engine": "4s", "finish": "eco", "price": 6000})
	_verifier(r["ok"], "un autre nom passe")


func _sauvegarde() -> void:
	print("Sauvegardes incomplètes ou abîmées : refusées proprement")
	var m := _monde(6, 5)
	var w: T.World = m[0]
	_offre(w, m[1], {"type": "outillage", "qui": "directeur_usine", "gain": 0.04, "cout": 50000.0})
	var texte := JSON.stringify(SV.world_to_dict(w, {"joueur": 0}))
	_verifier(SV.world_from_dict(JSON.parse_string(texte))[0] != null, "la sauvegarde intacte se relit")
	var cas := {
		"entreprises absentes": func(d): d["monde"].erase("companies"),
		"aucune entreprise": func(d): d["monde"]["companies"] = [],
		"joueur hors limites": func(d): d["interface"]["joueur"] = 7,
		"détenteur de brevet inconnu": func(d): d["monde"]["patents"]["x"] = {"holder": 9, "t": 3},
		"offre sans identifiant": func(d): d["monde"]["offres"][0].erase("id"),
		"offre d'une entreprise inconnue": func(d): d["monde"]["offres"][0]["company"] = "Personne",
		"modèle remplacé inconnu": func(d): d["monde"]["companies"][0]["models"][0]["replaces"] = 99,
		"modèle sans fiche": func(d): d["monde"]["companies"][0]["models"][0].erase("spec"),
		"entreprise sans trésorerie": func(d): d["monde"]["companies"][1].erase("cash"),
		"monde absent": func(d): d.erase("monde"),
	}
	for nom in cas:
		var d: Dictionary = JSON.parse_string(texte)
		cas[nom].call(d)
		var r: Array = SV.world_from_dict(d)
		_verifier(r[0] == null and String(r[1]).begins_with("Sauvegarde incomplète"), "%s : %s" % [nom, r[1]])
	# écriture : fichier remplacé seulement une fois relu, ancienne partie gardée
	var chemin := "user://essai_a8.json"
	_verifier(SV.save(w, chemin, {"joueur": 0}) == "", "première écriture")
	C.advance(w)
	_verifier(SV.save(w, chemin, {"joueur": 0}) == "" and FileAccess.file_exists(chemin + ".bak") and not FileAccess.file_exists(chemin + ".tmp"),
			"seconde écriture : l'ancienne partie reste dans le fichier .bak, pas de fichier temporaire oublié")
	var neuf = SV.load(chemin)[0]
	var ancien = SV.load(chemin + ".bak")[0]
	_verifier(neuf != null and ancien != null and neuf.t == ancien.t + 1, "les deux fichiers se relisent, à un trimestre d'écart")
	var abime := FileAccess.open(chemin, FileAccess.WRITE)
	abime.store_string("{\"format\": \"motor-empire\", \"tronqu")
	abime.close()
	var repli := SV.load(chemin)
	_verifier(repli[0] != null and repli[0].t == ancien.t and String(repli[3]).contains("précédente"),
			"sauvegarde abîmée : la précédente (.bak) est reprise, avec un message (%s)" % repli[3])
	for f in [chemin, chemin + ".bak"]:
		DirAccess.remove_absolute(f)


func _compteurs() -> void:
	print("Comptes et tirages")
	var m := _monde(6, 5)
	var w: T.World = m[0]
	var j: T.Company = m[1]
	j.cash += 1000000.0
	var c0 := j.cash
	_avancer(w, j)
	var ecart_normal: float = absf((j.cash - c0) - j.last["flow"])
	c0 = j.cash
	var o := _offre(w, j, {"type": "pret", "qui": "banquier", "places": 50, "montant": 50 * D.CAPEX_UNIT, "taux": 0.01, "echeances": 12})
	O.accepter(w, j, o["id"])
	_avancer(w, j)
	_verifier(ecart_normal < 1.0 and absf((j.cash - c0) - j.last["flow"]) < 1.0 and j.last.get("loan_in", 0.0) == 50 * D.CAPEX_UNIT,
			"le flux de trésorerie compte le capital du prêt, encaissé et remboursé (écart %.2f €)" % absf((j.cash - c0) - j.last["flow"]))
	# le client d'une flotte n'est plus lié au tirage qui choisit la famille
	var fam: T.Model = j.active_models()[0]
	fam.last["sold"] = 80
	j.contrats.clear()
	var clients := {}
	var graine0: int = w.seed
	for s in 400:
		w.seed = s
		var r := O._tirage(w, j)
		r.randf()
		if r.randi() % 3 != 0:
			continue          # les cas où la flotte, première de trois familles possibles, serait retenue
		var f := O._flotte(w, j)
		if not f.is_empty():
			clients[f["client"]] = clients.get(f["client"], 0) + 1
	w.seed = graine0
	_verifier(clients.size() >= 2, "clients tirés quand la flotte est retenue parmi trois familles : %s" % str(clients))
