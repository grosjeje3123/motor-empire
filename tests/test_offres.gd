# Offres ponctuelles (règles 0.8) : génération justifiée, pas d'argent gratuit, livraisons et pénalités,
# échéancier du prêt, expiration, unicité, réponse des IA, sauvegarde et reprise.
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


## Partie 0.8 : Minerva fondée avec un break (comme le joueur scripté des scénarios), n trimestres joués,
## sans répondre aux offres.
func _monde(n: int = 6, graine: int = 5) -> Array:
	var w := IA.new_world(graine, false, null, true, 1960, true, "0.8")
	var j := T.Company.new("Minerva", false)
	w.companies.insert(0, j)
	C.execute(w, j, {"cmd": "found", "capacity": 200, "dealers": ["residentiel", "bourgeois"]})
	C.execute(w, j, {"cmd": "design_model", "name": "Familiale", "body": "break", "engine": "4s", "finish": "eco", "price": 6040, "immediate": true})
	for i in n:
		C.advance(w)
		w.news.clear()
		for o in O.pendantes(w, j):
			w.offres.erase(o)          # on ne garde aucune offre spontanée : les cas sont construits à la main
	return [w, j]


func _entreprise(w: T.World, nom: String) -> T.Company:
	for c in w.companies:
		if c.name == nom:
			return c
	return null


func _offre(w: T.World, c: T.Company, o: Dictionary) -> Dictionary:
	w.offre_seq += 1
	o["id"] = w.offre_seq
	o["company"] = c.name
	o["t"] = w.t                # comme une offre née au calcul du trimestre précédent (voir O.tours_restants)
	o["expire"] = w.t + 1
	w.offres.append(o)
	return o


func _initialize() -> void:
	D.charger()

	print("Génération")
	var m := _monde()
	var w: T.World = m[0]
	var j: T.Company = m[1]
	var fam: T.Model = j.active_models()[0]
	fam.last["sold"] = 80
	var f := O._flotte(w, j)
	_verifier(f.get("type", "") == "flotte" and f["body"] == "break" and f["qte"] >= 20 and f["qte"] <= 150 and int(f["qte"]) % 5 == 0,
			"flotte proposée pour le break vendu : %s" % (O.resume(f) if not f.is_empty() else "rien"))
	var net: float = fam.price * (1 - D.SALES_RATE)
	_verifier(f.get("prix", 0.0) <= D.OFFRES["flotte"]["prix_max"] * net + 10 and f.get("prix", 0.0) >= D.OFFRES["flotte"]["prix_min"] * net - 10,
			"prix de flotte : remise sur le prix net de commission (%.0f pour %.0f net)" % [f.get("prix", 0.0), net])
	fam.last["sold"] = 10
	_verifier(O._flotte(w, j).is_empty(), "pas de flotte pour un modèle qui ne se vend pas (10 voitures)")
	j.last["util"] = 0.6
	_verifier(O._pret(w, j).is_empty() and O._outillage(w, j).is_empty(), "usine à 60 % : ni prêt ni modernisation")
	j.last["util"] = 0.99
	fam.last["missed"] = 60
	fam.last["prod"] = 200
	var cash0 := j.cash
	j.cash = 100000.0
	var pr := O._pret(w, j)
	_verifier(pr.get("type", "") == "pret" and pr["places"] >= 50, "usine pleine, clients perdus, trésorerie courte : prêt proposé (%s)" % (O.resume(pr) if not pr.is_empty() else "rien"))
	j.cash = 5000000.0
	_verifier(O._pret(w, j).is_empty(), "trésorerie abondante : pas de prêt")
	j.cash = cash0
	j.offres_mem["util_1"] = 0.99
	var ou := O._outillage(w, j)
	_verifier(ou.get("type", "") == "outillage" and ou["cout"] > 0, "usine pleine deux trimestres : modernisation proposée (%s)" % (O.resume(ou) if not ou.is_empty() else "rien"))
	j.offres_mem["util_1"] = 0.5
	_verifier(O._outillage(w, j).is_empty(), "un seul trimestre plein : pas de modernisation")
	_offre(w, j, f)
	_verifier(O._proposer(w, j).is_empty(), "une offre en attente : pas de deuxième offre")

	print("Pas d'argent gratuit")
	m = _monde()
	w = m[0]
	j = m[1]
	j.cash = 200000.0
	var v0 := j.value()
	var o := _offre(w, j, {"type": "pret", "qui": "banquier", "places": 60, "montant": 60 * D.CAPEX_UNIT, "taux": 0.01, "echeances": 12})
	var r := C.execute(w, j, {"cmd": "offer_accept", "offer": o["id"]})
	_verifier(r["ok"] and absf(j.value() - v0) < 0.01 and j.pending_capacity == 60 and j.prets.size() == 1,
			"prêt accepté : valeur inchangée (%.2f → %.2f), 60 places commandées" % [v0, j.value()])
	v0 = j.value()
	var cash := j.cash
	o = _offre(w, j, {"type": "outillage", "qui": "directeur_usine", "gain": 0.04, "cout": 100000.0})
	var cout_avant := E.unit_cost(j.active_models()[0].spec, j, w)
	r = C.execute(w, j, {"cmd": "offer_accept", "offer": o["id"]})
	# 0.8a9 : la modernisation est une dépense du trimestre, payée avec ses frais (et non plus portée à l'usine)
	_verifier(r["ok"] and absf(j.spend.get("outillage", 0.0) - 100000.0) < 0.01 and absf(j.cash - cash) < 0.01,
			"modernisation acceptée : 100 000 € inscrits aux frais du trimestre")
	_verifier(absf(E.unit_cost(j.active_models()[0].spec, j, w) - 0.96 * cout_avant) < 0.01, "modernisation : coût de revient −4 %")
	v0 = j.value()
	o = _offre(w, j, {"type": "flotte", "qui": "directrice", "client": "une entreprise de la région", "body": "break", "qte": 60, "prix": 5000.0, "delai": 3})
	r = C.execute(w, j, {"cmd": "offer_accept", "offer": o["id"]})
	_verifier(r["ok"] and absf(j.value() - v0) < 0.01 and j.contrats.size() == 1, "commande de flotte acceptée : rien n'est payé d'avance")
	r = C.execute(w, j, {"cmd": "offer_accept", "offer": o["id"]})
	_verifier(not r["ok"], "une offre acceptée n'existe plus : seconde réponse refusée (%s)" % r["message"])

	print("Livraisons, pénalités, échéancier")
	var k: Dictionary = j.contrats[0]
	var fleet_total := 0.0
	var penalites := 0.0
	var interets := 0.0
	var capital := 0.0
	for q in 3:
		C.advance(w)
		w.news.clear()
		fleet_total += j.last.get("fleet_rev", 0.0)
		penalites += j.last.get("penalty", 0.0)
		capital += j.last.get("loan_principal", 0.0)
	_verifier(j.contrats.is_empty() and absf(fleet_total - 60 * 5000.0) < 0.01 and penalites == 0.0,
			"flotte honorée en 3 trimestres : %.0f € encaissés, aucune pénalité" % fleet_total)
	# échéancier : 12 trimestres à capital constant, intérêts sur le restant
	for q in 9:
		C.advance(w)
		w.news.clear()
		capital += j.last.get("loan_principal", 0.0)
	_verifier(j.prets.is_empty() and absf(capital - 60 * D.CAPEX_UNIT) < 0.01, "prêt soldé en 12 trimestres : capital remboursé %.0f €" % capital)

	# pénalité plafonnée : plus aucun break en vente
	m = _monde()
	w = m[0]
	j = m[1]
	o = _offre(w, j, {"type": "flotte", "qui": "maire", "client": "la commune", "body": "utilitaire", "qte": 50, "prix": 4000.0, "delai": 2})
	r = C.execute(w, j, {"cmd": "offer_accept", "offer": o["id"]})
	_verifier(not r["ok"], "commande d'utilitaires refusée sans utilitaire en vente (%s)" % r["message"])
	o = _offre(w, j, {"type": "flotte", "qui": "directrice", "client": "une entreprise de la région", "body": "break", "qte": 100, "prix": 5000.0, "delai": 2})
	C.execute(w, j, {"cmd": "offer_accept", "offer": o["id"]})
	E.retire_model(w, j, j.active_models()[0])
	penalites = 0.0
	for q in 2:
		C.advance(w)
		w.news.clear()
		penalites += j.last.get("penalty", 0.0)
	var plafond: float = 100 * 5000.0 * D.OFFRES["flotte"]["penalite_plafond"]
	_verifier(j.contrats.is_empty() and absf(penalites - plafond) < 0.01, "rien livré : pénalité plafonnée à %.0f € (%.0f)" % [plafond, penalites])

	print("Expiration, unicité, IA")
	m = _monde()
	w = m[0]
	j = m[1]
	o = _offre(w, j, {"type": "outillage", "qui": "directeur_usine", "gain": 0.04, "cout": 100000.0})
	C.advance(w)
	var encore := not O.trouver(w, j, o["id"]).is_empty()
	w.news.clear()
	C.advance(w)
	var expiree := false
	for n in w.news:
		if String(n).begins_with("Sans réponse"):
			expiree = true
	_verifier(encore and O.trouver(w, j, o["id"]).is_empty() and expiree, "sans réponse, l'offre reste deux trimestres puis expire, avec une nouvelle")
	var ids := {}
	var doublon := false
	m = _monde(40, 9)
	w = m[0]
	# on rejoue une partie complète en gardant les offres : ids uniques, au plus une offre par entreprise
	w = IA.new_world(9, false, null, true, 1960, true, "0.8")
	j = T.Company.new("Minerva", false)
	w.companies.insert(0, j)
	C.execute(w, j, {"cmd": "found", "capacity": 200, "dealers": ["residentiel", "bourgeois"]})
	C.execute(w, j, {"cmd": "design_model", "name": "Familiale", "body": "break", "engine": "4s", "finish": "eco", "price": 6040, "immediate": true})
	var max_par := 0
	var ia_restantes := 0
	var faites := 0
	while w.t < w.end_t:
		C.advance(w)
		w.news.clear()
		var par := {}
		for x in w.offres:
			if ids.has(x["id"]) and ids[x["id"]] != x["company"]:
				doublon = true
			if not ids.has(x["id"]):
				faites += 1
			ids[x["id"]] = x["company"]
			par[x["company"]] = par.get(x["company"], 0) + 1
		for nom in par:
			max_par = maxi(max_par, par[nom])
		# les IA répondent au trimestre suivant : leurs offres ne survivent jamais à une décision
		for x in w.offres:
			if x["company"] != j.name and int(x["t"]) < w.t:
				ia_restantes += 1
	_verifier(not doublon and max_par <= 1, "partie complète : %d offres, identifiants uniques, au plus une offre en attente par entreprise" % faites)
	_verifier(ia_restantes == 0, "les IA répondent à leurs offres dès leur décision suivante")
	var reponses := 0
	for c in w.companies:
		for kk in c.ai_mem:
			if String(kk).begins_with("offres_"):
				reponses += int(c.ai_mem[kk])
	_verifier(reponses > 0, "les IA ont reçu et tranché des offres (%d réponses)" % reponses)

	print("Commande déclinée : elle passe à un concurrent")
	var rival = null
	var corps := ""
	for essai in [[24, 5], [24, 21], [32, 5], [32, 9]]:      # les concurrents n'ont d'abord que citadine et coupé
		if rival != null:
			break
		m = _monde(essai[0], essai[1])
		w = m[0]
		j = m[1]
		for c in w.companies:
			if c == j or rival != null:
				continue
			for b in O.CLIENTS:
				if E.fleet_model(c, b) != null and c.contrats.is_empty() and O.pendantes(w, c).is_empty():
					rival = c
					corps = b
					break
	_verifier(rival != null, "un concurrent vend une carrosserie de flotte (%s %s)" % [rival.name if rival else "?", corps])
	if rival != null:
		o = _offre(w, j, {"type": "flotte", "qui": "directrice", "client": "une entreprise de la région", "body": corps, "qte": 40,
				"prix": 5000.0, "delai": 3, "remise": 0.87})
		r = C.execute(w, j, {"cmd": "offer_decline", "offer": o["id"]})
		var passee: Array = w.offres.filter(func(x): return x["company"] != j.name and (x.get("de", []) as Array).has(j.name))
		_verifier(passee.size() == 1 and "se tourne vers" in r["message"],
				"déclinée par le joueur, elle est proposée à %s : « %s »" % [passee[0]["company"] if passee else "personne", r["message"]])
		if passee.size() == 1:
			var x: Dictionary = passee[0]
			var mx = E.fleet_model(_entreprise(w, x["company"]), corps)
			_verifier(absf(x["prix"] - D.rnd10(mx.price * (1 - D.SALES_RATE) * 0.87)) < 0.01 and x["qte"] == 40 and O.tours_restants(w, x) == 2,
					"même remise sur le prix de son modèle, même quantité, deux trimestres")
			w.news.clear()
			C.advance(w)
			var confie := false
			for n in w.news:
				if "confie à" in String(n):
					confie = true
			var repondue := O.trouver(w, _entreprise(w, x["company"]), x["id"]).is_empty()
			var pris: bool = not _entreprise(w, x["company"]).contrats.is_empty()
			_verifier(repondue and (pris == confie), "l'IA répond à son tour ; si elle accepte, le joueur l'apprend (%s)" % ("acceptée" if pris else "déclinée"))
	# une IA décline : le joueur reçoit la commande, avec ses deux trimestres
	m = _monde(8, 23)
	w = m[0]
	j = m[1]
	var ia = w.companies[1]
	o = {"type": "flotte", "qui": "directrice", "client": "une coopérative agricole", "body": "break", "qte": 5000, "prix": 5000.0,
			"delai": 3, "remise": 0.87}
	w.offre_seq += 1
	o["id"] = w.offre_seq
	o["company"] = ia.name
	o["t"] = w.t
	o["expire"] = w.t + 1
	w.offres.append(o)
	w.news.clear()
	C.advance(w)
	var recue: Array = O.pendantes(w, j).filter(func(x): return (x.get("de", []) as Array).has(ia.name))
	var annonce := false
	for n in w.news:
		if String(n).begins_with("Offre à étudier") and "n'a pas donné suite" in String(n):
			annonce = true
	_verifier(recue.size() == 1 and O.tours_restants(w, recue[0]) == 2 and annonce,
			"déclinée par %s (commande démesurée), elle arrive au joueur avec deux trimestres et une nouvelle" % ia.name)

	print("Revendication du personnel")
	m = _monde(8, 31)
	w = m[0]
	j = m[1]
	j.last["util"] = 0.9
	j.profit_hist = [50000.0, 60000.0, 40000.0, 70000.0]
	var rv := O._revendication(w, j)
	_verifier(rv.get("type", "") == "revendication" and rv["prime"] >= 10000.0 and int(rv["prime"]) % 5000 == 0,
			"usine pleine, année bénéficiaire : le personnel demande une prime (%s)" % (O.resume(rv) if not rv.is_empty() else "rien"))
	j.profit_hist = [50000.0, -90000.0, 10000.0, 20000.0]
	_verifier(O._revendication(w, j).is_empty(), "année en perte : pas de revendication")
	j.profit_hist = [50000.0, 60000.0, 40000.0, 70000.0]
	j.last["util"] = 0.5
	_verifier(O._revendication(w, j).is_empty(), "usine à moitié vide : pas de revendication")
	# acceptée : la prime est dans les frais du trimestre
	o = _offre(w, j, {"type": "revendication", "qui": "delegue", "prime": 40000.0})
	r = C.execute(w, j, {"cmd": "offer_accept", "offer": o["id"]})
	C.advance(w)
	w.news.clear()
	_verifier(r["ok"] and absf(j.last.get("prime", 0.0) - 40000.0) < 0.01, "acceptée : prime de 40 000 € dans les frais du trimestre")
	# refusée, risque forcé à 100 % : grève, production réduite
	var risque_avant: float = D.OFFRES["revendication"]["risque"]
	D.OFFRES["revendication"]["risque"] = 1.0
	o = _offre(w, j, {"type": "revendication", "qui": "delegue", "prime": 40000.0})
	r = C.execute(w, j, {"cmd": "offer_decline", "offer": o["id"]})
	var greve_t := j.greve_t
	var t_greve := w.t
	C.advance(w)
	w.news.clear()
	var plafond_greve: int = int(j.capacity * (1.0 - D.OFFRES["revendication"]["greve"]))
	var produites := 0
	for mm in j.active_models():
		produites += int(mm.last.get("prod", 0))
	_verifier(greve_t == t_greve and "débraye" in r["message"] and produites <= plafond_greve,
			"refusée (risque forcé) : grève, %d voitures produites pour %d places (plafond %d)" % [produites, j.capacity, plafond_greve])
	D.OFFRES["revendication"]["risque"] = 0.0
	o = _offre(w, j, {"type": "revendication", "qui": "delegue", "prime": 40000.0})
	r = C.execute(w, j, {"cmd": "offer_decline", "offer": o["id"]})
	_verifier(j.greve_t == greve_t and "le travail continue" in r["message"], "refusée (risque nul) : pas de grève")
	D.OFFRES["revendication"]["risque"] = risque_avant
	_verifier(O._revendication(w, j).is_empty(), "pas de nouvelle revendication dans les deux ans qui suivent une grève")
	var doc0 := SV.world_to_dict(w, {})
	var w0: T.World = SV.world_from_dict(JSON.parse_string(JSON.stringify(doc0)))[0]
	_verifier(w0.companies[0].greve_t == j.greve_t, "la grève est gardée dans la sauvegarde")

	print("Terrain à prix d'ami")
	m = _monde(8, 37)
	w = m[0]
	j = m[1]
	var tr := O._terrain(w, j)
	_verifier(tr.get("type", "") == "terrain" and not j.dealers.has(tr["district"]) and E.lot_owner(w, tr["lot"]) == null
			and absf(tr["prix"] - round(tr["prix_normal"] * D.OFFRES["terrain"]["part"] / 1000.0) * 1000.0) < 0.01,
			"le maire propose un terrain libre là où l'on n'est pas, à %d %% du prix (%s)" % [int(round(100 * D.OFFRES["terrain"]["part"])), O.resume(tr) if not tr.is_empty() else "rien"])
	if not tr.is_empty():
		var ch := O.chiffres(w, j, tr)
		_verifier(ch.has("marge") and ch.has("clients") and ch["possible"], "la carte donne la prévision (%.0f € de marge par trimestre après frais)" % ch["marge"])
		v0 = j.value()
		cash = j.cash
		o = _offre(w, j, tr)
		r = C.execute(w, j, {"cmd": "offer_accept", "offer": o["id"]})
		_verifier(r["ok"] and j.dealers.has(tr["district"]) and j.lots.get(tr["district"]) == tr["lot"] and absf(j.cash - (cash - tr["prix"])) < 0.01
				and absf(j.value() - v0) < 0.01, "acceptée : concession ouverte sur ce terrain, au prix réduit, valeur inchangée (%s)" % r["message"])
		# le même terrain ne peut plus être proposé, ni accepté deux fois
		var tr2 := O._terrain(w, j)
		_verifier(tr2.is_empty() or tr2["lot"] != tr["lot"], "le terrain pris n'est plus proposé")
		var autre: T.Company = w.companies[1]
		o = _offre(w, autre, tr.duplicate())
		_verifier(O.impossible(w, autre, o) != "" and not C.execute(w, autre, {"cmd": "offer_accept", "offer": o["id"]})["ok"],
				"un concurrent ne peut plus l'accepter : « %s »" % O.impossible(w, autre, o))
		w.offres.erase(o)

	print("Match de presse")
	# il faut un modèle récent et un concurrent dans la même carrosserie : on cherche chez les trois maisons
	var es := {}
	var qui: T.Company = null
	for essai in [[24, 5], [24, 21], [32, 9]]:
		m = _monde(essai[0], essai[1])
		w = m[0]
		for c in w.companies:
			if es.is_empty():
				es = O._essai(w, c)
				qui = c
		if not es.is_empty():
			break
	_verifier(es.get("type", "") == "essai" and es["proba"] >= 0.05 and es["proba"] <= 0.95,
			"la journaliste propose un match (%s : %s ; %d chances sur 10)" % [qui.name if qui else "?", O.resume(es) if not es.is_empty() else "rien", int(round(10 * es.get("proba", 0.0)))])
	if not es.is_empty():
		var rep0 := qui.reputation
		w.offre_seq += 1
		es["id"] = w.offre_seq
		es["company"] = qui.name
		es["t"] = w.t
		es["expire"] = w.t + 1
		w.offres.append(es)
		w.news.clear()
		var err := O.accepter(w, qui, es["id"])
		var attendu: float = D.clampx(rep0 + (5.0 if es["gagne"] else -5.0))
		_verifier(err == "" and absf(qui.reputation - attendu) < 0.001, "accepté : la réputation suit le verdict (%.1f → %.1f)" % [rep0, qui.reputation])
		_verifier(w.news.size() > 0 and String(w.news[-1]).begins_with("Match de "), "le verdict paraît dans les nouvelles : %s" % (w.news[-1] if w.news.size() > 0 else "rien"))
		# une IA décide sur le pronostic, comme le joueur : elle accepte à six chances sur dix au moins
		for proba in [0.3, 0.59, 0.6, 0.9]:
			var es_ia := O._essai(w, qui)
			es_ia["proba"] = proba
			w.offre_seq += 1
			es_ia["id"] = w.offre_seq
			es_ia["company"] = qui.name
			es_ia["t"] = w.t
			es_ia["expire"] = w.t + 1
			w.offres.append(es_ia)
			var rep_ia := qui.reputation
			IA.answer_offers(w, qui)
			_verifier((qui.reputation != rep_ia) == (proba >= 0.6), "pronostic à %d %% : l'IA %s" % [int(round(100 * proba)), "accepte" if proba >= 0.6 else "décline"])

	print("Transfert de technologie")
	m = _monde(8, 41)
	w = m[0]
	j = m[1]
	var cle := ""
	for tk in D.TECHS:
		if cle == "" and not j.techs.has(tk.key) and not w.patents.has(tk.key) and w.year() >= tk.year and E.tech_terms(w, j, tk.key)[0]:
			cle = tk.key
	_verifier(cle != "", "une technologie libre à chercher (%s)" % cle)
	if cle != "":
		j.research = cle
		j.rd_progress[cle] = 0.0
		j.rd_budget = 50000.0
		var tf := O._transfert(w, j)
		var cout_tech: float = D.TECH[cle].cost
		_verifier(tf.get("type", "") == "transfert" and absf(tf["prix"] - maxf(10000.0, round(cout_tech * 1.5 / 5000.0) * 5000.0)) < 0.01,
				"l'ingénieur propose le savoir-faire à 150 %% de ce qui reste (%s)" % (O.resume(tf) if not tf.is_empty() else "rien"))
		j.rd_progress[cle] = 0.8 * cout_tech
		_verifier(O._transfert(w, j).is_empty(), "presque fini (20 % restants) : pas d'offre")
		j.rd_progress[cle] = 0.0
		if not tf.is_empty():
			o = _offre(w, j, tf)
			r = C.execute(w, j, {"cmd": "offer_accept", "offer": o["id"]})
			var tout_de_suite: bool = j.techs.has(cle) and j.research == null and w.patents.has(cle) and w.patents[cle]["holder"] == j
			C.advance(w)
			w.news.clear()
			_verifier(r["ok"] and tout_de_suite and absf(j.last.get("transfert", 0.0) - tf["prix"]) < 0.01,
					"accepté : technologie et brevet acquis tout de suite, prix dans les frais du trimestre (%s)" % r["message"])
			# une IA ne paie que pour une course au brevet
			var ia2: T.Company = w.companies[1]
			var cle2 := ""
			for tk in D.TECHS:
				if cle2 == "" and not ia2.techs.has(tk.key) and not w.patents.has(tk.key) and w.year() >= tk.year and E.tech_terms(w, ia2, tk.key)[0]:
					cle2 = tk.key
			if cle2 != "":
				ia2.research = cle2
				ia2.rd_progress[cle2] = 0.0
				ia2.cash = 5000000.0
				var tf2 := O._transfert(w, ia2)
				tf2["rivaux"] = []
				w.offre_seq += 1
				tf2["id"] = w.offre_seq
				tf2["company"] = ia2.name
				tf2["t"] = w.t
				tf2["expire"] = w.t + 1
				w.offres.append(tf2)
				IA.answer_offers(w, ia2)
				var sans_course: bool = not ia2.techs.has(cle2)
				tf2 = O._transfert(w, ia2)
				tf2["rivaux"] = ["Minerva"]
				w.offre_seq += 1
				tf2["id"] = w.offre_seq
				tf2["company"] = ia2.name
				tf2["t"] = w.t
				tf2["expire"] = w.t + 1
				w.offres.append(tf2)
				IA.answer_offers(w, ia2)
				_verifier(sans_course and ia2.rd_progress[cle2] >= D.TECH[cle2].cost - 0.5, "l'IA ne paie que pour gagner une course au brevet")

	print("Sauvegarde et reprise")
	m = _monde(8, 13)
	w = m[0]
	j = m[1]
	o = _offre(w, j, {"type": "flotte", "qui": "directrice", "client": "une coopérative agricole", "body": "break", "qte": 45, "prix": 5100.0, "delai": 3})
	C.execute(w, j, {"cmd": "offer_accept", "offer": o["id"]})
	o = _offre(w, j, {"type": "pret", "qui": "banquier", "places": 50, "montant": 50 * D.CAPEX_UNIT, "taux": 0.01, "echeances": 12})
	C.execute(w, j, {"cmd": "offer_accept", "offer": o["id"]})
	_offre(w, j, {"type": "outillage", "qui": "directeur_usine", "gain": 0.04, "cout": 90000.0})
	var doc := SV.world_to_dict(w, {"joueur": 0})
	var w2: T.World = SV.world_from_dict(JSON.parse_string(JSON.stringify(doc)))[0]
	for q in 6:
		C.advance(w)
		C.advance(w2)
		w.news.clear()
		w2.news.clear()
	var a := JSON.stringify(SV.world_to_dict(w, {}))
	var b := JSON.stringify(SV.world_to_dict(w2, {}))
	_verifier(w2.companies[0].contrats.size() == w.companies[0].contrats.size() and absf(w2.companies[0].value() - w.companies[0].value()) < 1.0,
			"reprise avec flotte, prêt et offre en attente : même valeur six trimestres plus tard (%.0f / %.0f)" % [w.companies[0].value(), w2.companies[0].value()])

	print("TOUT BON" if echecs == 0 else "%d ÉCHEC(S)" % echecs)
	quit(0 if echecs == 0 else 1)
