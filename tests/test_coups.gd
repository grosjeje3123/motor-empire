# Coups bas (règles 0.9), sans affichage : espionnage, débauchage, sabotage, service de sécurité ; coûts, issues,
# délais, refus ; les concurrents en usent aussi ; rien de tout cela en règles 0.8. Code de sortie : 0 si tout est bon.
extends SceneTree

const D = preload("res://moteur/D.gd")
const T = preload("res://moteur/types.gd")
const E = preload("res://moteur/moteur.gd")
const C = preload("res://moteur/commandes.gd")
const K = preload("res://moteur/coups.gd")
const IA = preload("res://moteur/ia.gd")
const SV = preload("res://moteur/sauvegarde.gd")

var echecs := 0


func _verifier(cond: bool, quoi: String) -> void:
	print(("  ok      " if cond else "  ÉCHEC   ") + quoi)
	if not cond:
		echecs += 1


func _monde(graine: int, regles := "0.9") -> T.World:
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


## Cherche une graine où le coup a l'issue voulue (le tirage dépend de la graine, du trimestre, des noms et du type).
func _graine(type: String, reussi: bool, decouvert: bool, preparer: Callable = Callable()) -> Array:
	for g in range(1, 400):
		var w := _monde(g)
		if preparer.is_valid():
			preparer.call(w)
		var hasard := RandomNumberGenerator.new()
		hasard.seed = hash([w.seed, w.t, "Minerva", type, "Rival", "coup"])
		var ch := K.chiffres(w, w.companies[0], type, w.companies[1])
		var r1 := hasard.randf() < float(ch["reussite"])
		var r2 := hasard.randf() < float(ch["decouvert"])
		if r1 == reussi and r2 == decouvert:
			return [w, ch]
	return []


func _initialize() -> void:
	D.charger()
	print("Espionnage")
	var prep := func(w): w.companies[1].techs.append("mono")
	var cas := _graine("espionnage", true, false, prep)
	var w: T.World = cas[0]
	var p: T.Company = w.companies[0]
	var q: T.Company = w.companies[1]
	var ch: Dictionary = cas[1]
	_verifier(ch["possible"] and ch["tech"] == "mono" and absf(ch["gain"] - 0.35 * D.TECH["mono"].cost) < 1.0 and ch["cout"] >= 50000.0,
			"contre un concurrent qui maîtrise la monocoque : %.0f à gagner pour %.0f, %d %% de réussite, %d %% d'être découvert" % [ch["gain"], ch["cout"], int(100 * ch["reussite"]), int(100 * ch["decouvert"])])
	var rep := p.reputation
	var r := C.execute(w, p, {"cmd": "coup", "kind": "espionnage", "target": "Rival"})
	_verifier(r["ok"] and r["reussi"] and not r["decouvert"] and absf(p.rd_progress.get("mono", 0.0) - ch["gain"]) < 1.0 and K.voit_projets(w, p, q)
			and absf(p.spend.get("coups", 0.0) - ch["cout"]) < 0.01 and absf(p.reputation - rep) < 0.001, "réussi et discret : plans copiés, projets visibles, coût aux frais du trimestre (%s)" % r["message"])
	var encore := C.execute(w, p, {"cmd": "coup", "kind": "sabotage", "target": "Rival"})
	_verifier(not encore["ok"], "un seul coup par trimestre (%s)" % encore["message"])
	C.advance(w)
	w.news.clear()
	_verifier(absf(p.last.get("coups", 0.0) - ch["cout"]) < 0.01, "la dépense est au compte de résultat")
	var tot := C.execute(w, p, {"cmd": "coup", "kind": "espionnage", "target": "Rival"})
	_verifier(not tot["ok"] and "trimestre" in tot["message"], "même coup, même cible : pas avant un an (%s)" % tot["message"])
	for i in 4:
		C.advance(w)
	_verifier(not K.voit_projets(w, p, q), "un an plus tard, on ne voit plus ses projets")
	cas = _graine("espionnage", false, true, prep)
	w = cas[0]
	p = w.companies[0]
	rep = p.reputation
	r = C.execute(w, p, {"cmd": "coup", "kind": "espionnage", "target": "Rival"})
	_verifier(r["ok"] and not r["reussi"] and r["decouvert"] and absf(p.reputation - (rep - 3.0)) < 0.01 and absf(r["cout"] - 3.0 * cas[1]["cout"]) < 1.0
			and p.rd_progress.get("mono", 0.0) == 0.0 and w.news.any(func(n): return "Scandale" in n),
			"manqué et découvert : amende de deux fois le coût, réputation −3, scandale dans la presse")

	print("Débauchage")
	var prep2 := func(w2):
		w2.companies[1].research = "mono"
		w2.companies[1].rd_progress["mono"] = 300000.0
		w2.companies[0].research = "soupapes" if D.TECH.has("soupapes") else D.TECHS[1].key
	cas = _graine("debauchage", true, false, prep2)
	w = cas[0]
	p = w.companies[0]
	q = w.companies[1]
	var mien: String = p.research
	r = C.execute(w, p, {"cmd": "coup", "kind": "debauchage", "target": "Rival"})
	_verifier(r["ok"] and r["reussi"] and absf(q.rd_progress["mono"] - (300000.0 - 0.3 * D.TECH["mono"].cost)) < 1.0
			and absf(p.rd_progress.get(mien, 0.0) - 0.25 * D.TECH[mien].cost) < 1.0, "réussi : son programme recule de 30 %% de son coût, le nôtre avance d'un quart (%s)" % r["message"])
	cas = _graine("debauchage", false, false, prep2)
	w = cas[0]
	p = w.companies[0]
	r = C.execute(w, p, {"cmd": "coup", "kind": "debauchage", "target": "Rival"})
	_verifier(r["ok"] and not r["reussi"] and absf(r["cout"] - cas[1]["frais_echec"]) < 1.0 and r["cout"] < cas[1]["cout"], "refusé par l'ingénieur : seuls les frais d'approche (%.0f)" % r["cout"])
	w = _monde(3)
	var sans := C.execute(w, w.companies[0], {"cmd": "coup", "kind": "debauchage", "target": "Rival"})
	_verifier(not sans["ok"], "cible sans programme de recherche : impossible (%s)" % sans["message"])

	print("Sabotage")
	cas = _graine("sabotage", true, false)
	w = cas[0]
	p = w.companies[0]
	q = w.companies[1]
	var temoin: T.World = SV.world_from_dict(JSON.parse_string(JSON.stringify(SV.world_to_dict(w, {}))))[0]
	for m in q.active_models():
		m.auto_prod = false
		m.target = 400
	for m in temoin.companies[1].active_models():
		m.auto_prod = false
		m.target = 400
	r = C.execute(w, p, {"cmd": "coup", "kind": "sabotage", "target": "Rival"})
	_verifier(cas[1]["reparation"] > 0.0 and absf(q.spend.get("coups", 0.0) - cas[1]["reparation"]) < 1.0, "réussi : la remise en état est à la charge de la victime (%.0f)" % cas[1]["reparation"])
	C.advance(w)
	C.advance(temoin)
	var fait := 0
	var normal := 0
	for m in q.active_models():
		fait += int(m.last.get("prod", 0))
	for m in temoin.companies[1].active_models():
		normal += int(m.last.get("prod", 0))
	_verifier(absf(float(q.last.get("coups", 0.0)) - cas[1]["reparation"]) < 1.0, "la réparation est au compte de résultat de la victime")
	_verifier(r["ok"] and r["reussi"] and normal == 200 and fait == 100, "réussi : l'usine visée sort %d voitures au lieu de %d ce trimestre" % [fait, normal])
	C.advance(w)
	fait = 0
	for m in q.active_models():
		fait += int(m.last.get("prod", 0))
	_verifier(fait == 200, "le trimestre suivant, elle retrouve sa capacité")
	cas = _graine("sabotage", true, true)
	w = cas[0]
	p = w.companies[0]
	rep = p.reputation
	r = C.execute(w, p, {"cmd": "coup", "kind": "sabotage", "target": "Rival"})
	_verifier(r["decouvert"] and absf(p.reputation - (rep - 4.0)) < 0.01 and r["cout"] >= cas[1]["cout"] + 150000.0 - 1.0, "découvert : 150 000 d'amende et réputation −4")

	print("Service de sécurité")
	w = _monde(5)
	p = w.companies[0]
	q = w.companies[1]
	var nu := K.chiffres(w, p, "sabotage", q)
	_verifier(C.execute(w, q, {"cmd": "set_security", "on": true})["ok"] and q.securite, "le concurrent engage un service de sécurité")
	var garde := K.chiffres(w, p, "sabotage", q)
	_verifier(absf(garde["reussite"] - 0.4 * nu["reussite"]) < 1e-9 and absf(garde["decouvert"] - 2.0 * nu["decouvert"]) < 1e-9,
			"contre lui : réussite %d %% au lieu de %d, découverte %d %% au lieu de %d" % [int(100 * garde["reussite"]), int(100 * nu["reussite"]), int(round(100 * garde["decouvert"])), int(100 * nu["decouvert"])])
	C.advance(w)
	_verifier(absf(q.last.get("coups", 0.0) - K.cout_securite(w)) < 1500.0 and q.last.get("coups", 0.0) > 0, "il le paie chaque trimestre (%.0f)" % q.last.get("coups", 0.0))
	var w2: T.World = SV.world_from_dict(JSON.parse_string(JSON.stringify(SV.world_to_dict(w, {}))))[0]
	_verifier(w2.companies[1].securite and w2.regles == "0.9", "la sauvegarde garde le service et les règles 0.9")

	print("Garde-fous")
	var w8 := _monde(5, "0.8")
	_verifier(not C.execute(w8, w8.companies[0], {"cmd": "coup", "kind": "sabotage", "target": "Rival"})["ok"]
			and not C.execute(w8, w8.companies[0], {"cmd": "set_security", "on": true})["ok"], "règles 0.8 : ni coups bas ni service de sécurité")
	w = _monde(5)
	p = w.companies[0]
	_verifier(not C.execute(w, p, {"cmd": "coup", "kind": "sabotage", "target": "Minerva"})["ok"] and not C.execute(w, p, {"cmd": "coup", "kind": "sabotage", "target": "Personne"})["ok"]
			and not C.execute(w, p, {"cmd": "coup", "kind": "poison", "target": "Rival"})["ok"], "soi-même, une cible inconnue, un coup inconnu : refusés")
	p.cash = 0.0
	p.debt = p.credit_line()
	_verifier(not C.execute(w, p, {"cmd": "coup", "kind": "espionnage", "target": "Rival"})["ok"] and not p.coups_mem.has("_"), "sans financement : refusé, sans rien consommer")

	print("Les concurrents en usent aussi")
	var coups := 0
	var contre_joueur := 0
	var parties := 0
	for g in 12:
		var wi := IA.new_world(500 + g, false, "Généraliste", false, 1960, true, "0.9", 1.0, 0.93)
		parties += 1
		while wi.t < wi.end_t:
			C.advance(wi)
			for n in wi.news:
				if "Scandale" in n or "débauche" in n or "Incident à l'usine" in n:
					coups += 1
				if "notre" in n.to_lower() and ("sabot" in n.to_lower() or "ingénieurs" in n or "bureau d'études" in n):
					contre_joueur += 1
			wi.news.clear()
	_verifier(coups >= 3, "en %d parties automatiques : %d coups visibles dans la presse, dont %d annoncés à la victime" % [parties, coups, contre_joueur])
	var w80 := IA.new_world(501, false, "Généraliste", false, 1960, true, "0.8", 1.0, 0.93)
	var vus := 0
	while w80.t < w80.end_t:
		C.advance(w80)
		for n in w80.news:
			if "Scandale" in n or "débauche" in n or "Incident à l'usine" in n:
				vus += 1
		w80.news.clear()
	_verifier(vus == 0, "en règles 0.8 : aucun")
	print("TOUT BON" if echecs == 0 else "%d ÉCHEC(S)" % echecs)
	quit(0 if echecs == 0 else 1)
