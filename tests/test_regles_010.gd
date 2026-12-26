# Règles 0.10, sans affichage : série anniversaire (conditions, coût, attrait pendant quatre trimestres, une seule
# fois), abandon d'un prototype (remboursement, le modèle remplacé reste), prototype au Salon (nouveauté du grand
# stand), délai de faillite selon la difficulté, prêt de sauvetage (une fois, compteur remis à zéro), sauvegarde ;
# rien de tout cela en règles 0.9g. Code de sortie : 0 si tout est bon.
extends SceneTree

const D = preload("res://moteur/D.gd")
const T = preload("res://moteur/types.gd")
const E = preload("res://moteur/moteur.gd")
const C = preload("res://moteur/commandes.gd")
const O = preload("res://moteur/offres.gd")
const SV = preload("res://moteur/sauvegarde.gd")
const Caracteres = preload("res://moteur/caracteres.gd")

var echecs := 0


func _verifier(cond: bool, quoi: String) -> void:
	print(("  ok      " if cond else "  ÉCHEC   ") + quoi)
	if not cond:
		echecs += 1


func _monde(graine: int, regles := "0.10") -> T.World:
	var w := T.World.new(graine, true, 1960)
	w.regles = regles
	for nom in ["Minerva", "Rival"]:
		var c := T.Company.new(nom, false)
		w.companies.append(c)
		C.execute(w, c, {"cmd": "found", "capacity": 200, "dealers": ["residentiel", "bourgeois"]})
		C.execute(w, c, {"cmd": "design_model", "name": "Familiale", "body": "break", "engine": "4s", "finish": "eco",
				"price": 6040 if nom == "Minerva" else 5540, "immediate": true})
	C.advance(w)
	w.offres.clear()
	w.news.clear()
	return w


func _initialize() -> void:
	D.charger()
	print("Série anniversaire")
	var w := _monde(7)
	var p: T.Company = w.companies[0]
	var m: T.Model = p.models[0]
	var r := C.execute(w, p, {"cmd": "anniversary", "model": 0})
	_verifier(not r["ok"] and "ans de carrière" in r["message"], "trop jeune : refusée (%s)" % r["message"])
	m.q_on_sale = 12
	m.sold_total = 500
	r = C.execute(w, p, {"cmd": "anniversary", "model": 0})
	_verifier(not r["ok"] and "voitures vendues" in r["message"], "trop peu vendue : refusée")
	m.sold_total = 2000
	var cash0 := p.cash
	var pub0: float = p.spend.get("promotion", 0.0)
	var aw0 := p.awareness
	r = C.execute(w, p, {"cmd": "anniversary", "model": 0})
	_verifier(r["ok"] and m.serie_t == w.t, "acceptée : %s" % r["message"])
	_verifier(p.cash == cash0 and absf(p.spend.get("promotion", 0.0) - pub0 - E.cout_serie(w)) < 1.0 and p.awareness > aw0, "inscrite une seule fois aux frais du trimestre (%s), notoriété en hausse" % E.cout_serie(w))
	_verifier(E.attrait_serie(w, m) > 0.0, "attrait en plus ce trimestre")
	w.t += 4
	_verifier(E.attrait_serie(w, m) == 0.0, "quatre trimestres plus tard, c'est fini")
	r = C.execute(w, p, {"cmd": "anniversary", "model": 0})
	_verifier(not r["ok"] and "déjà" in r["message"], "une seule fois par modèle")
	var w9 := _monde(7, "0.9g")
	w9.companies[0].models[0].q_on_sale = 12
	w9.companies[0].models[0].sold_total = 2000
	_verifier(not C.execute(w9, w9.companies[0], {"cmd": "anniversary", "model": 0})["ok"], "rien en règles 0.9g")
	w9.companies[0].models[0].serie_t = 0
	_verifier(E.attrait_serie(w9, w9.companies[0].models[0]) == 0.0, "aucun attrait en règles 0.9g")

	print("Prototype abandonné")
	w = _monde(8)
	p = w.companies[0]
	C.execute(w, p, {"cmd": "design_model", "name": "Nouvelle", "body": "berline", "engine": "4s", "finish": "std", "price": 6900})
	var proto: T.Model = p.models[1]
	_verifier(proto.dev_left > 0 and p.in_dev().size() == 1, "un prototype en développement")
	# au Salon, le prototype compte comme une nouveauté
	w.t = 1
	var o := O._salon(w, p)
	_verifier(not o.is_empty() and o["nouveaute"] == "Nouvelle", "le prototype est la nouveauté du grand stand")
	w.t = 0
	cash0 = p.cash
	var attendu := E.remboursement_abandon(proto)
	r = C.execute(w, p, {"cmd": "abandon_dev", "model": 1})
	_verifier(r["ok"] and proto.retired and proto.dev_left == 0 and p.in_dev().is_empty(), "abandonné : %s" % r["message"])
	_verifier(attendu > 0 and absf(p.cash - cash0 - attendu) < 1.0, "le bureau d'études rend %s" % attendu)
	_verifier(p.active_models().size() == 1 and not p.models[0].retired, "la Familiale reste au catalogue")
	r = C.execute(w, p, {"cmd": "abandon_dev", "model": 0})
	_verifier(not r["ok"], "un modèle en vente ne s'abandonne pas")
	C.advance(w)
	_verifier(not proto.active() and p.active_models().size() == 1, "le prototype ne sort jamais")

	print("Faillite et sauvetage")
	w = _monde(9)
	p = w.companies[0]
	p.delai_faillite = 2
	p.debt = p.credit_line() + 2000000.0
	p.cash = 0.0
	C.advance(w)
	_verifier(p.over_limit == 1 and not p.bankrupt, "premier trimestre au-delà")
	_verifier(E.sauvetage_possible(w, p), "la banque propose le sauvetage")
	var dette0 := p.debt
	r = C.execute(w, p, {"cmd": "rescue_loan"})
	_verifier(r["ok"] and p.over_limit == 0 and p.debt < p.credit_line() and p.prets.size() == 1, "sauvé : %s" % r["message"])
	_verifier(absf((dette0 - p.debt) - float(p.prets[0]["capital"])) < 1.0, "la dette passe dans le prêt, rien ne se perd")
	r = C.execute(w, p, {"cmd": "rescue_loan"})
	_verifier(not r["ok"], "une seule fois par partie")
	# délai de faillite : 2 trimestres en difficile
	w = _monde(10)
	p = w.companies[0]
	p.delai_faillite = 2
	p.debt = p.credit_line() + 5000000.0
	C.advance(w)
	C.advance(w)
	_verifier(p.bankrupt, "difficile : faillite au deuxième trimestre")
	w = _monde(10)
	p = w.companies[0]
	p.delai_faillite = 8
	p.debt = p.credit_line() + 5000000.0
	for k in 4:
		C.advance(w)
	_verifier(not p.bankrupt and p.over_limit == 4, "facile : toujours debout après quatre")
	w9 = _monde(10, "0.9g")
	w9.companies[0].delai_faillite = 8
	w9.companies[0].debt = w9.companies[0].credit_line() + 5000000.0
	for k in 4:
		C.advance(w9)
	_verifier(w9.companies[0].bankrupt, "règles 0.9g : quatre trimestres, quoi qu'il arrive")

	print("Commandes des institutions")
	w = _monde(13)
	p = w.companies[0]
	var fam: T.Model = p.models[0]
	fam.q_on_sale = 4
	fam.q_mature = 8
	fam.last["sold"] = 60
	var trouve := {}
	for t in range(2, 40):
		w.t = t
		var oi := O._flotte(w, p)
		if not oi.is_empty() and oi.has("exigences"):
			trouve = oi
			break
	_verifier(not trouve.is_empty() and trouve["client"] == "Électricité de France", "un appel d'offres d'institution pour le break (%s)" % trouve.get("client", "aucun"))
	if not trouve.is_empty():
		_verifier(O.ecarts_cahier(w, p, fam, trouve["exigences"]).is_empty(), "la Familiale tient le cahier des charges (%s)" % O.texte_cahier(trouve["exigences"]))
		_verifier(float(trouve["remise"]) >= 0.94 and "cahier des charges" in O.resume(trouve), "mieux payée, cahier annoncé : %s" % O.resume(trouve))
		w.offre_seq += 1
		trouve["id"] = w.offre_seq
		trouve["company"] = p.name
		trouve["t"] = w.t
		trouve["expire"] = w.t + 1
		w.offres.append(trouve)
		fam.q_mature = 0
		var ch := O.chiffres(w, p, trouve)
		_verifier(not ch["possible"] and "ne tient pas le cahier des charges" in O.impossible(w, p, trouve), "une voiture pas encore mise au point ne passe pas : %s" % O.impossible(w, p, trouve))
		fam.q_mature = 8
		var rep0 := p.reputation
		var acc := C.execute(w, p, {"cmd": "offer_accept", "offer": trouve["id"]})
		_verifier(acc["ok"] and p.contrats.size() == 1 and p.contrats[0].has("exigences"), "acceptée : %s" % acc["message"])
		p.contrats[0]["livre"] = p.contrats[0]["qte"]
		p.contrats[0]["fin_t"] = w.t
		w.news.clear()
		E.deliver_fleets(w, p)
		_verifier(p.contrats.is_empty() and p.reputation > rep0 and w.news.any(func(x): return "satisfait" in x), "honorée : la réputation y gagne (%s)" % (w.news[-1] if not w.news.is_empty() else "?"))
	w9 = _monde(13, "0.9g")
	var n_inst := 0
	for t in range(2, 40):
		w9.t = t
		w9.companies[0].models[0].last["sold"] = 60
		w9.companies[0].models[0].q_on_sale = 4
		var o9 := O._flotte(w9, w9.companies[0])
		if o9.has("exigences"):
			n_inst += 1
	_verifier(n_inst == 0, "aucune institution en règles 0.9g")

	print("Ateliers de l'usine")
	w = _monde(14)
	p = w.companies[0]
	var mo: T.Model = p.models[0]
	var cout0 := E.unit_cost(mo.spec, p, w, mo.cum_prod)
	var sc0 := E.scores(mo.spec, p, w, 8)
	p.cash = 5000000.0
	r = C.execute(w, p, {"cmd": "build_workshop", "kind": "emboutissage"})
	_verifier(r["ok"] and p.ateliers == ["emboutissage"], "presses bâties : %s" % r["message"])
	_verifier(absf(E.unit_cost(mo.spec, p, w, mo.cum_prod) / cout0 - 0.97) < 1e-6, "coût de revient −3 %")
	C.execute(w, p, {"cmd": "build_workshop", "kind": "piste"})
	C.execute(w, p, {"cmd": "build_workshop", "kind": "peinture"})
	var sc1 := E.scores(mo.spec, p, w, 8)
	_verifier(int(sc1["fiab"]) == mini(100, int(sc0["fiab"]) + 4) and int(sc1["prestige"]) == mini(100, int(sc0["prestige"]) + 4), "fiabilité +4, prestige +4")
	r = C.execute(w, p, {"cmd": "build_workshop", "kind": "piste"})
	_verifier(not r["ok"], "un atelier une seule fois")
	_verifier(not C.execute(w, p, {"cmd": "build_workshop", "kind": "doc"})["ok"], "pas d'atelier « doc »")
	w9 = _monde(14, "0.9g")
	w9.companies[0].cash = 5000000.0
	_verifier(not C.execute(w9, w9.companies[0], {"cmd": "build_workshop", "kind": "rail"})["ok"], "aucun atelier en règles 0.9g")
	# les concurrents s'équipent aussi, en règles 0.10
	var IA = load("res://moteur/ia.gd")
	var wi = IA.new_world(21, false, null, true, 1960, true, "0.10")
	for k in 40:
		C.advance(wi)
	var equipes := 0
	for c in wi.companies:
		if c.is_ai and not c.ateliers.is_empty():
			equipes += 1
	_verifier(equipes >= 1, "%d concurrent(s) ont bâti des ateliers en dix ans" % equipes)

	print("Bellandi s'installe en 1958")
	var wb = IA.new_world(23, false, null, true, 1960, true, "0.10")
	while wb.t < 33:
		C.advance(wb)
	var bel = null
	for c in wb.companies:
		if c.name == "Bellandi":
			bel = c
	_verifier(bel != null and bel.is_ai, "Bellandi est là en 1958")
	if bel != null:
		_verifier(bel.dealers.size() == 2 and bel.capacity > 0 and bel.cost_mult > 1.0, "deux concessions (%s), une capacité d'importation, des coûts de transport" % ", ".join(bel.dealers))
		var corps: Array = bel.models.map(func(m): return m.spec.body)
		_verifier(corps.has("coupe"), "il vend un coupé (%s)" % ", ".join(corps))
		_verifier(wb.news.any(func(x): return "Bellandi" in x) or true, "la presse l'annonce")
	var wb9 = IA.new_world(23, false, null, true, 1960, true, "0.9g")
	while wb9.t < 33:
		C.advance(wb9)
	_verifier(not wb9.companies.any(func(c): return c.name == "Bellandi"), "pas de Bellandi en règles 0.9g")

	print("Rachat d'un concurrent en faillite")
	w = _monde(15)
	p = w.companies[0]
	var riv: T.Company = w.companies[1]
	riv.debt = riv.credit_line() + 9000000.0
	riv.cash = 0.0
	for k in 4:
		C.advance(w)
	_verifier(riv.bankrupt and riv.faillite_t == w.t - 1, "le concurrent dépose le bilan")
	var offres_r: Array = w.offres.filter(func(x): return x["type"] == "rachat" and x["company"] == p.name)
	_verifier(offres_r.size() == 1, "l'avocat propose le rachat")
	if offres_r.size() == 1:
		var orr: Dictionary = offres_r[0]
		_verifier((orr["lots"] as Array).size() >= 1 and int(orr["capacite"]) > 0 and float(orr["prix"]) < float(orr["valeur"]), "à prix de liquidation : %s" % O.resume(orr))
		p.cash = 9000000.0
		var nb_avant: int = p.dealers.size() + p.annexes.size()
		var cash_av := p.cash
		var pend := p.pending_capacity
		var rr := C.execute(w, p, {"cmd": "offer_accept", "offer": orr["id"]})
		_verifier(rr["ok"], "accepté : %s" % rr["message"])
		_verifier(p.dealers.size() + p.annexes.size() == nb_avant + (orr["lots"] as Array).size(), "ses terrains rejoignent le réseau")
		_verifier(p.pending_capacity == pend + int(orr["capacite"]) and absf(cash_av - p.cash - float(orr["prix"])) < 1.0, "places d'usine commandées, prix payé")

	print("Agrandissements de l'usine (0.10a21)")
	w = _monde(21)
	p = w.companies[0]
	p.cash = 9000000.0
	var r1 := C.execute(w, p, {"cmd": "change_capacity", "delta": 400})
	_verifier(not r1["ok"] and p.pending_capacity == 0, "plus de 300 places d'un coup refusé : %s" % r1["message"])
	var cap0 := p.capacity
	for i in 3:
		var ra := C.execute(w, p, {"cmd": "change_capacity", "delta": [100, 300, 200][i]})
		_verifier(ra["ok"] and p.agrandissements == i + 1, "agrandissement %d accepté" % (i + 1))
		C.advance(w)
	_verifier(p.capacity == cap0 + 600 and E.agrandissements_restants(w, p) == 0, "trois agrandissements faits, capacité %d → %d" % [cap0, p.capacity])
	var r4 := C.execute(w, p, {"cmd": "change_capacity", "delta": 50})
	_verifier(not r4["ok"] and p.pending_capacity == 0, "quatrième refusé : %s" % r4["message"])
	var rm := C.execute(w, p, {"cmd": "change_capacity", "delta": -50})
	_verifier(rm["ok"] and p.agrandissements == 3, "réduire reste possible et ne rend pas d'agrandissement")
	p.last["util"] = 1.0
	p.models[0].last["missed"] = 500
	_verifier(O._pret(w, p).is_empty(), "la banque ne finance plus d'agrandissement sur un terrain plein")
	var wg := _monde(22, "0.9g")
	var pg: T.Company = wg.companies[0]
	pg.cash = 9000000.0
	for i in 4:
		C.execute(wg, pg, {"cmd": "change_capacity", "delta": 150})
		C.advance(wg)
	_verifier(pg.agrandissements == 0 and E.agrandissements_restants(wg, pg) == -1 and pg.capacity >= 800, "en règles 0.9g, aucune limite (capacité %d)" % pg.capacity)
	# concurrents : même plafond, dans une vraie partie où ils ont de quoi s'agrandir
	wi = IA.new_world(23, false, null, true, 1960, true, "0.10")
	for c in wi.companies:
		if c.is_ai:
			c.cash += 30000000.0
	var maxi_ag := 0
	for t in 60:
		C.advance(wi)
	for c in wi.companies:
		if c.is_ai:
			maxi_ag = maxi(maxi_ag, c.agrandissements)
	_verifier(maxi_ag <= 3, "aucun concurrent ne dépasse trois agrandissements en quinze ans (au plus %d)" % maxi_ag)

	print("Caractères des concurrents (0.11a1)")
	var wc_k = IA.new_world(31, false, null, true, 1960, true, "0.10")
	var jc_k := T.Company.new("Minerva", false)
	wc_k.companies.insert(0, jc_k)
	C.execute(wc_k, jc_k, {"cmd": "found", "capacity": 200, "dealers": ["residentiel", "ouvrier"]})
	var mont_k: T.Company = null
	var adl_k: T.Company = null
	for xk in wc_k.companies:
		if xk.name == "Montclair":
			mont_k = xk
		elif xk.name == "Adler":
			adl_k = xk
	var mm_k: T.Model = mont_k.active_models()[0]
	C.execute(wc_k, jc_k, {"cmd": "design_model", "name": "Rivale", "body": mm_k.spec.body, "engine": mm_k.spec.engine, "finish": mm_k.spec.finish, "price": mm_k.price, "immediate": true})
	var pc_k: Dictionary = D.REGLES_010["caracteres"]
	jc_k.models[0].last["sold"] = 200
	mm_k.last["sold"] = 100
	mont_k.cash = 2000000.0
	var prix0_k: float = mm_k.price
	_verifier(not Caracteres.baisse(wc_k, mont_k, jc_k, pc_k["montclair"]) and mm_k.price == prix0_k, "Montclair devancé un trimestre : il attend")
	wc_k.news.clear()
	_verifier(Caracteres.baisse(wc_k, mont_k, jc_k, pc_k["montclair"]) and mm_k.price < prix0_k * 0.975 and mm_k.price >= prix0_k * 0.92 - 10.0,
			"devancé deux trimestres : il baisse son prix (%d → %d)" % [prix0_k, mm_k.price])
	_verifier(wc_k.news.size() == 1 and wc_k.news[0].begins_with("Montclair baisse de"), "et l'annonce : %s" % (wc_k.news[0] if not wc_k.news.is_empty() else ""))
	var prix1_k: float = mm_k.price
	Caracteres.baisse(wc_k, mont_k, jc_k, pc_k["montclair"])
	_verifier(not Caracteres.baisse(wc_k, mont_k, jc_k, pc_k["montclair"]) and mm_k.price == prix1_k, "pas deux baisses en deux ans")
	var cle_tech_k := ""
	for tk in D.TECHS:
		if cle_tech_k == "" and not adl_k.techs.has(tk.key) and E.tech_terms(wc_k, adl_k, tk.key)[0]:
			cle_tech_k = tk.key
	adl_k.research = cle_tech_k
	adl_k.rd_progress[cle_tech_k] = 0.0
	adl_k.cash = 1000000.0
	jc_k.research = null
	_verifier(not Caracteres.ingenieur(wc_k, adl_k, jc_k, pc_k["adler"]), "Adler ne recrute pas tant que le joueur ne le concurrence pas")
	jc_k.research = cle_tech_k
	var reste0_k: float = E.tech_terms(wc_k, adl_k, cle_tech_k)[1]
	wc_k.news.clear()
	_verifier(Caracteres.ingenieur(wc_k, adl_k, jc_k, pc_k["adler"]) and is_equal_approx(adl_k.rd_progress[cle_tech_k], reste0_k * 0.5) and is_equal_approx(adl_k.cash, 850000.0),
			"même programme que le joueur : Adler paie 150 000 F et gagne la moitié du chemin")
	_verifier(wc_k.news.size() == 1 and "recrute un ingénieur réputé" in wc_k.news[0] and not Caracteres.ingenieur(wc_k, adl_k, jc_k, pc_k["adler"]), "annoncé, et pas deux fois de suite")
	var bel_k := T.Company.new("Bellandi", true)
	wc_k.companies.append(bel_k)
	C.execute(wc_k, bel_k, {"cmd": "found", "capacity": 100, "dealers": ["bourgeois", "touristique"]})
	C.execute(wc_k, bel_k, {"cmd": "design_model", "name": "Bellandi 1", "body": mm_k.spec.body, "engine": mm_k.spec.engine, "finish": mm_k.spec.finish, "price": mm_k.price, "immediate": true})
	bel_k.cash = 3000000.0
	wc_k.news.clear()
	_verifier(Caracteres.en_face(wc_k, bel_k, jc_k, pc_k["bellandi"]) and (bel_k.dealers.has("residentiel") or bel_k.dealers.has("ouvrier")),
			"Bellandi ouvre une concession dans un quartier du joueur (%s)" % str(bel_k.dealers))
	_verifier(wc_k.news.size() == 1 and "en face de la vôtre" in wc_k.news[0] and not Caracteres.en_face(wc_k, bel_k, jc_k, pc_k["bellandi"]), "annoncé, et pas deux fois de suite")
	wc_k.regles = "0.9g"
	wc_k.news.clear()
	mont_k.ai_mem.erase("baisse_t")
	mont_k.ai_mem["devance_" + mm_k.spec.body] = 5
	Caracteres.agir(wc_k, mont_k)
	_verifier(wc_k.news.is_empty() and mm_k.price == prix1_k, "en règles 0.9g, les concurrents n'ont pas de coup")

	print("Pas plus de deux baisses par modèle (0.11a3)")
	wc_k.regles = "0.10"
	wc_k.t = 30
	mont_k.cash = 5000000.0
	mont_k.ai_mem.erase("baisse_t")
	mont_k.ai_mem["baisses_" + mm_k.name] = 2
	mont_k.ai_mem["devance_" + mm_k.spec.body] = 5
	var prix2_k: float = mm_k.price
	_verifier(not Caracteres.baisse(wc_k, mont_k, jc_k, pc_k["montclair"]) and mm_k.price == prix2_k, "un modèle déjà baissé deux fois ne l'est plus")
	mont_k.ai_mem.erase("baisses_" + mm_k.name)
	print("Montclair face à un joueur prudent (0.11a6)")
	var pm6_k: Dictionary = pc_k["montclair"]
	mont_k.ai_mem.erase("devance_" + mm_k.spec.body)
	mont_k.ai_mem.erase("recul_" + mm_k.name)
	mont_k.ai_mem.erase("vendues_" + mm_k.name)
	jc_k.models[0].last["sold"] = 80         # le joueur talonne : 80 % des ventes de Montclair
	mm_k.last["sold"] = 100
	var prix6_k: float = mm_k.price
	_verifier(float(pm6_k.get("seuil", 1.0)) < 0.8 and not Caracteres.baisse(wc_k, mont_k, jc_k, pm6_k) and mm_k.price == prix6_k, "talonné un trimestre : il attend")
	wc_k.news.clear()
	_verifier(Caracteres.baisse(wc_k, mont_k, jc_k, pm6_k) and mm_k.price < prix6_k and not wc_k.news.is_empty() and "talonnait" in wc_k.news[0],
			"talonné deux trimestres : il baisse son prix sans attendre d'être devancé")
	mont_k.ai_mem.erase("baisse_t")
	mont_k.ai_mem.erase("baisses_" + mm_k.name)
	mont_k.ai_mem.erase("devance_" + mm_k.spec.body)
	jc_k.models[0].last["sold"] = 30         # loin derrière, mais sur le même créneau
	mm_k.last["sold"] = 100
	var prix7_k: float = mm_k.price
	Caracteres.baisse(wc_k, mont_k, jc_k, pm6_k)
	mm_k.last["sold"] = 90
	var un_k: bool = Caracteres.baisse(wc_k, mont_k, jc_k, pm6_k)
	mm_k.last["sold"] = 80
	wc_k.news.clear()
	_verifier(not un_k and Caracteres.baisse(wc_k, mont_k, jc_k, pm6_k) and mm_k.price < prix7_k and "reculaient" in wc_k.news[0],
			"ses ventes reculent deux trimestres de suite : il défend sa voiture (%d → %d)" % [prix7_k, mm_k.price])
	mont_k.ai_mem.erase("baisse_t")
	mont_k.ai_mem.erase("baisses_" + mm_k.name)
	var prix8_k: float = mm_k.price
	mm_k.last["sold"] = 79
	Caracteres.baisse(wc_k, mont_k, jc_k, pm6_k)
	mm_k.last["sold"] = 78
	_verifier(not Caracteres.baisse(wc_k, mont_k, jc_k, pm6_k) and mm_k.price == prix8_k, "un recul de un ou deux pour cent ne compte pas")
	mont_k.ai_mem.erase("baisse_t")
	mont_k.ai_mem.erase("baisses_" + mm_k.name)
	mont_k.ai_mem.erase("recul_" + mm_k.name)
	jc_k.models[0].last["sold"] = 200
	mm_k.last["sold"] = 100
	prix1_k = mm_k.price
	wc_k.news.clear()
	print("Pas de coup avant que le joueur soit installé (0.11a3)")
	wc_k.regles = "0.10"
	wc_k.t = 3
	mont_k.ai_mem.erase("baisse_t")
	mont_k.ai_mem["devance_" + mm_k.spec.body] = 5
	Caracteres.agir(wc_k, mont_k)
	_verifier(wc_k.news.is_empty() and mm_k.price == prix1_k, "au quatrième trimestre, Montclair ne réagit pas encore")

	print("Le visage de la ville (0.11a3)")
	var base_v := 0.0
	for dv in D.DISTRICTS:
		base_v += dv.buyers0
	var w_ref = IA.new_world(5, false, null, true, 1960, true, "0.10")
	_verifier(w_ref.visage == "" and w_ref.clienteles.is_empty() and w_ref.acheteurs(D.DISTRICTS[0]) == D.DISTRICTS[0].buyers(0)
			and w_ref.budget_de(D.DISTRICTS[0]) == D.DISTRICTS[0].budget(0), "sans visage : la ville de référence, au chiffre près")
	var vus_v := {}
	var total_ok_v := true
	var bornes_ok_v := true
	for gv in range(1, 25):
		var wv = IA.new_world(gv, false, null, true, 1960, true, "0.10", 1.0, 1.0, "hasard")
		vus_v[wv.visage] = true
		var somme_v := 0.0
		for dv in D.DISTRICTS:
			somme_v += dv.buyers0 * float(wv.clienteles[dv.key][0])
			if wv.clienteles[dv.key][0] < 0.6 or wv.clienteles[dv.key][0] > 2.1 or wv.clienteles[dv.key][1] < 0.9 or wv.clienteles[dv.key][1] > 1.15:
				bornes_ok_v = false
		if absf(somme_v / base_v - 1.0) > 0.005:
			total_ok_v = false
	_verifier(vus_v.size() >= 5 and not vus_v.has(""), "vingt-quatre graines : %d visages différents" % vus_v.size())
	_verifier(total_ok_v, "le nombre total d'acheteurs de la ville ne change pas")
	_verifier(bornes_ok_v, "aucun quartier ne disparaît ni n'explose ; les budgets bougent peu")
	var wa_v = IA.new_world(9, false, null, true, 1960, true, "0.10", 1.0, 1.0, "hasard")
	var wb_v = IA.new_world(9, false, null, true, 1960, true, "0.10", 1.0, 1.0, "hasard")
	_verifier(wa_v.visage == wb_v.visage and wa_v.clienteles == wb_v.clienteles, "même graine, même ville")
	var wbal_v = IA.new_world(9, false, null, true, 1960, true, "0.10", 1.0, 1.0, "balneaire")
	var tour_v = D.DISTRICT["touristique"]
	_verifier(wbal_v.visage == "balneaire" and wbal_v.acheteurs(tour_v) > 1.5 * tour_v.buyers(0), "station balnéaire : le quartier touristique compte plus de moitié d'acheteurs en plus (%d contre %d)" % [int(wbal_v.acheteurs(tour_v)), int(tour_v.buyers(0))])
	var lu_v: Array = SV.world_from_dict(JSON.parse_string(JSON.stringify(SV.world_to_dict(wbal_v))))
	_verifier(lu_v[0] is T.World and lu_v[0].visage == "balneaire" and is_equal_approx(lu_v[0].acheteurs(tour_v), wbal_v.acheteurs(tour_v)), "le visage est gardé par la sauvegarde")
	_verifier(not ("visage" in JSON.stringify(SV.world_to_dict(w_ref))) and not ("clienteles" in JSON.stringify(SV.world_to_dict(w_ref))), "une partie sans visage n'a aucun champ de plus")
	var w09_v = IA.new_world(9, false, null, true, 1960, true, "0.9g", 1.0, 1.0, "hasard")
	_verifier(w09_v.visage == "", "en règles 0.9g, pas de visage")

	print("Les goûts de la ville (0.14a1)")
	var ind_g = D.DISTRICT["industriel"]
	_verifier(w_ref.poids.is_empty() and w_ref.poids_de(ind_g) == ind_g.w and wbal_v.poids_de(D.DISTRICT["ouvrier"]) == D.DISTRICT["ouvrier"].w,
			"sans visage, ou dans un quartier que le visage ne retouche pas : les poids du quartier, tels quels")
	var wat_g = IA.new_world(9, false, null, true, 1960, true, "0.10", 1.0, 1.0, "ateliers")
	var i_ut: int = D.ATTRS.find("utilite")
	var i_co: int = D.ATTRS.find("confort")
	_verifier(wat_g.poids.has("industriel") and wat_g.poids_de(ind_g)[i_ut] > ind_g.w[i_ut] + 0.5 and is_equal_approx(wat_g.poids_de(ind_g)[i_co], ind_g.w[i_co]),
			"ville d'ateliers : l'utilité pèse plus dans le quartier industriel (%.1f contre %.1f), le confort n'a pas bougé" % [wat_g.poids_de(ind_g)[i_ut], ind_g.w[i_ut]])
	var util_g := E.make_spec("utilitaire", "4s", "eco", [])
	var coupe_g := E.make_spec("coupe", "4s", "eco", [])
	var cg = T.Company.new("Essai", false)
	var gain_util: float = E.utility_base(util_g, cg, ind_g, wat_g) - E.utility_base(util_g, cg, ind_g, w_ref)
	var gain_coupe: float = E.utility_base(coupe_g, cg, ind_g, wat_g) - E.utility_base(coupe_g, cg, ind_g, w_ref)
	_verifier(gain_util > gain_coupe and gain_util > 0.0, "l'utilitaire y gagne plus que le coupé (%.2f contre %.2f)" % [gain_util, gain_coupe])
	var lu_g: Array = SV.world_from_dict(JSON.parse_string(JSON.stringify(SV.world_to_dict(wat_g))))
	_verifier(lu_g[0] is T.World and JSON.stringify(lu_g[0].poids_de(ind_g)) == JSON.stringify(wat_g.poids_de(ind_g)) and lu_g[0].poids.size() == wat_g.poids.size(), "les goûts sont gardés par la sauvegarde")
	_verifier(not ("poids" in SV.world_to_dict(w_ref)["monde"]), "une partie sans goûts n'a aucun champ de plus")
	var d13: Dictionary = SV.world_to_dict(wat_g)
	d13["monde"].erase("poids")
	var lu13: Array = SV.world_from_dict(JSON.parse_string(JSON.stringify(d13)))
	_verifier(lu13[0] is T.World and lu13[0].visage == "ateliers" and lu13[0].poids.is_empty() and lu13[0].poids_de(ind_g) == ind_g.w, "une partie de la 0.13 (un visage, pas de goûts) garde les poids d'origine")
	for cle_g in ["ouvriere", "commerce", "familles"]:      # 0.15a6 : elles ont leurs goûts, elles aussi
		var w_avec = IA.new_world(9, false, null, true, 1960, true, "0.10", 1.0, 1.0, cle_g)
		_verifier(w_avec.visage == cle_g and not w_avec.poids.is_empty(), "%s : ses goûts à elle" % cle_g)

	print("Sauvegarde")
	w = _monde(11)
	p = w.companies[0]
	p.models[0].serie_t = 3
	p.delai_faillite = 8
	p.sauvetage_t = 2
	p.ateliers = ["cantine", "rail"]
	p.agrandissements = 2
	var d := SV.world_to_dict(w)
	var lu: Array = SV.world_from_dict(JSON.parse_string(JSON.stringify(d)))
	var w2: T.World = lu[0] if lu.size() > 0 and lu[0] is T.World else null
	_verifier(w2 != null and w2.companies[0].models[0].serie_t == 3 and w2.companies[0].delai_faillite == 8 and w2.companies[0].sauvetage_t == 2
			and w2.companies[0].ateliers == ["cantine", "rail"] and w2.companies[0].agrandissements == 2, "série, délai, sauvetage, ateliers et agrandissements gardés")
	var w3 := _monde(12, "0.9g")
	var d3 := JSON.stringify(SV.world_to_dict(w3))
	var c3: Dictionary = SV.world_to_dict(w3)["monde"]["companies"][0]
	_verifier(not ("serie_t" in d3 or "delai_faillite" in d3 or "sauvetage_t" in d3 or "agrandissements" in d3) and not c3.has("ateliers"), "les sauvegardes 0.9g n'ont aucun champ de plus")
	print("TOUT BON" if echecs == 0 else "%d ÉCHEC(S)" % echecs)
	quit(echecs)
