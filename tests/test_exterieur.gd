# 0.15a7 : l'étranger (moteur/export.gd), les banques (moteur/banques.gd), les enchères (moteur/encheres.gd), la gamme de cinq.
#   godot --headless --path . --script res://tests/test_exterieur.gd
extends SceneTree
const IA = preload("res://moteur/ia.gd")
const E = preload("res://moteur/moteur.gd")
const C = preload("res://moteur/commandes.gd")
const D = preload("res://moteur/D.gd")
const T = preload("res://moteur/types.gd")
const Ex = preload("res://moteur/export.gd")
const Bq = preload("res://moteur/banques.gd")
const En = preload("res://moteur/encheres.gd")
const SV = preload("res://moteur/sauvegarde.gd")

var echecs := 0


func _verifier(cond: bool, quoi: String) -> void:
	print(("  ok      " if cond else "  ÉCHEC   ") + quoi)
	if not cond:
		echecs += 1


func _partie(chaine: bool, cap := 200, corps := "berline", fin := 1960) -> T.World:
	var w = IA.new_world(31, false, null, false, fin, true, "0.10")
	w.chaine = chaine
	var j := T.Company.new("Minerva", false)
	w.companies.insert(0, j)
	E.poser_cote(w)
	var lots := {"residentiel": E.free_lots(w, "residentiel")[0], "centre": E.free_lots(w, "centre")[0]}
	C.execute(w, j, {"cmd": "found", "capacity": cap, "dealers": lots.keys(), "lots": lots})
	var r: Dictionary = C.execute(w, j, {"cmd": "design_model", "name": "Une", "body": corps, "engine": "4s", "finish": "std", "price": 6900, "immediate": true})
	if not r["ok"]:
		print("  !! ", r["message"])
	j.gamme = 5 if chaine else 0
	return w


func _initialize() -> void:
	D.charger()
	print("L'étranger")
	var bel := Ex.un_pays("belgique")
	var sui := Ex.un_pays("suisse")
	_verifier(Ex.droit(bel, 0) == 0.18 and Ex.droit(bel, 36) < 0.18 and Ex.droit(bel, 60) < Ex.droit(bel, 40) and Ex.droit(bel, 73) > 0.0 and Ex.droit(bel, 74) == 0.0 and Ex.droit(sui, 90) == 0.12,
			"le droit de douane fond de 1959 à juillet 1968, sauf en Suisse (%s)" % str([36, 44, 56, 72].map(func(t): return snappedf(Ex.droit(bel, t), 0.001))))
	var w0 := _partie(false)
	_verifier(not C.execute(w0, w0.companies[0], {"cmd": "agence_ouvrir", "pays": "belgique"})["ok"], "sans « L'usine », pas d'étranger")
	var w := _partie(true, 300, "berline", 1975)
	var j: T.Company = w.companies[0]
	j.cash = 6000000.0
	_verifier(not C.execute(w, j, {"cmd": "agence_ouvrir", "pays": "allemagne"})["ok"], "l'Allemagne n'est pas ouverte en 1950")
	for i in 4:
		C.advance(w)
	print("  1951, une berline à 6 900 F, par pays (voitures, marge) :")
	for t in [4, 24, 48, 80]:
		w.t = t
		for x in Ex.pays():
			var a := Ex.prevision(w, j, x)
			var b := Ex.prevision(w, j, x, 1.0)
			print("    %d %-10s départ %4d v %8d F   installé %4d v %8d F   droit %.2f agence %d" % [w.year(), x["nom"], a[0], a[1], b[0], b[1], Ex.droit(x, t), Ex.prix_agence(w, x)])
	w.t = 4
	var cash := j.cash
	_verifier(C.execute(w, j, {"cmd": "agence_ouvrir", "pays": "belgique"})["ok"] and j.export.has("belgique"), "une agence à Bruxelles")
	_verifier(not C.execute(w, j, {"cmd": "agence_ouvrir", "pays": "belgique"})["ok"], "une seule par pays")
	var n0: int = j.models[0].sold_total
	C.advance(w)
	var e: Dictionary = j.last["export_pays"]["belgique"]
	_verifier(int(e["n"]) > 0 and j.models[0].sold_total - n0 == int(j.last["units"]) + int(e["n"]) and int(j.models[0].last["export"]) == int(e["n"]), "des voitures partent (%d), comptées à part de la ville (%d)" % [e["n"], j.last["units"]])
	_verifier(absf(j.cash - cash - j.last["flow"]) < 1.0, "la trésorerie suit le compte : %d" % int(j.cash - cash - j.last["flow"]))
	_verifier(j.last["export_frais"] > 0.0 and float(e["rev"]) < e["n"] * 6900.0, "l'importateur prend sa commission, l'agence se paie")
	for i in 12:
		C.advance(w)
	_verifier(float(j.export["belgique"]["noto"]) > 0.7, "la marque s'y fait connaître : %.2f" % float(j.export["belgique"]["noto"]))
	var s: Dictionary = JSON.parse_string(JSON.stringify(SV.world_to_dict(w)))
	var w2: T.World = SV.world_from_dict(s)[0]
	_verifier(absf(w2.companies[0].export["belgique"]["noto"] - j.export["belgique"]["noto"]) < 1e-6 and w2.companies[0].export["belgique"]["vendues"] == j.export["belgique"]["vendues"] and w2.companies[0].gamme == 5, "la sauvegarde garde les agences et la gamme de cinq")
	C.advance(w)
	C.advance(w2)
	_verifier(absf(w.companies[0].cash - w2.companies[0].cash) < 0.01, "la suite est la même après rechargement")
	_verifier(C.execute(w, j, {"cmd": "agence_fermer", "pays": "belgique"})["ok"] and j.export.is_empty(), "on peut fermer l'agence")
	print("Le partage entre pays (0.16a1)")
	_verifier(Ex.partager(1, [1, 1, 1], 0) == [1, 0, 0] and Ex.partager(1, [1, 1, 1], 1) == [0, 1, 0] and Ex.partager(1, [1, 1, 1], 2) == [0, 0, 1], "une voiture pour trois pays : elle part, chacun son tour")
	_verifier(Ex.partager(2, [1, 1, 1], 0) == [1, 1, 0] and Ex.partager(10, [10, 10, 10], 1) == [3, 4, 3] and Ex.partager(50, [10, 10, 10]) == [10, 10, 10] and Ex.partager(0, [3, 2]) == [0, 0], "rien ne reste au parc quand on attend dehors")
	var juste := true
	var des := RandomNumberGenerator.new()
	des.seed = 5
	for k in 3000:
		var qs := []
		for i in 1 + des.randi() % 4:
			qs.append(des.randi() % 60)
		var st: int = des.randi() % 120
		var pt: Array = Ex.partager(st, qs, k)
		var so: int = pt.reduce(func(a, b): return a + b, 0)
		juste = juste and so == mini(st, qs.reduce(func(a, b): return a + b, 0)) and range(qs.size()).all(func(i): return pt[i] >= 0 and pt[i] <= qs[i])
	_verifier(juste, "3 000 partages au hasard : le compte y est toujours, personne ne reçoit plus que sa commande")
	print("Les banques")
	for b in Bq.liste():
		print("    %-24s plafond %8d F  intérêts pour 500 000 F : %6d F  échéance %6d F  %s" % [b["nom"], Bq.plafond(j, b), Bq.interets(b, 500000), Bq.echeance(b, 500000), Bq.refus(j, b)])
	var wal := Bq.une("wallet")
	_verifier(Bq.refus(j, wal) == "" and not C.execute(w, j, {"cmd": "banque", "banque": "wallet", "montant": 9e8})["ok"], "le Comptoir prête, mais pas sans limite")
	cash = j.cash
	_verifier(C.execute(w, j, {"cmd": "banque", "banque": "wallet", "montant": 500000.0})["ok"] and absf(j.cash - cash - 500000.0) < 0.01, "500 000 F tout de suite")
	_verifier(Bq.refus(j, wal) != "" , "un prêt à la fois")
	var tot := 0.0
	for i in 8:
		C.advance(w)
	_verifier(Bq.pret(j, "wallet").is_empty(), "remboursé au bout de deux ans")
	C.execute(w, j, {"cmd": "banque", "banque": "wallet", "montant": 200000.0})
	cash = j.cash
	_verifier(C.execute(w, j, {"cmd": "banque_solder", "banque": "wallet"})["ok"] and absf(cash - j.cash - 200000.0) < 0.01 and j.prets.is_empty(), "on peut solder d'un coup")
	j.reputation = 30.0
	_verifier(Bq.refus(j, Bq.une("flandres")).contains("réputation"), "la Banque des Flandres regarde la réputation")
	print("Les enchères")
	var libres := []
	for q in D.DISTRICTS:
		for l in E.free_lots(w, q.key):
			libres.append(l)
	var pris := {}
	for l in libres:
		var r := En.rival(w, j, l)
		if not r.is_empty():
			pris[l] = r
	_verifier(pris.size() >= 1 and pris.size() < libres.size(), "des terrains convoités, pas tous : %d sur %d" % [pris.size(), libres.size()])
	if not pris.is_empty():
		var l: String = pris.keys()[0]
		var r: Dictionary = pris[l]
		j.cash = 9000000.0
		var q: String = D.LOTS[l].district
		_verifier(not C.execute(w, j, {"cmd": "dealer_open", "district": q, "lot": l})["ok"], "le prix affiché ne suffit plus")
		_verifier(En.rival(w, j, l)["plafond"] == r["plafond"], "rouvrir la fiche ne change rien")
		var w3: T.World = SV.world_from_dict(JSON.parse_string(JSON.stringify(SV.world_to_dict(w))))[0]
		var mise: float = r["prix"]
		var tours := 0
		while En.riposte(r, mise) > 0.0 and tours < 20:
			mise = En.arrondi(En.riposte(r, mise) * 1.08)
			tours += 1
		cash = j.cash
		_verifier(C.execute(w, j, {"cmd": "dealer_open", "district": q, "lot": l, "mise": mise})["ok"] and absf(cash - j.cash - mise) < 0.01 and E.lot_owner(w, l) == j, "au bout de %d tours, il est à nous pour %d F (affiché %d F)" % [tours, mise, r["prix"]])
		var j3: T.Company = w3.companies[0]
		var ce := C.execute(w3, j3, {"cmd": "enchere_ceder", "lot": l, "mise": 0})
		_verifier(ce["ok"] and E.lot_owner(w3, l) != null and E.lot_owner(w3, l) != j3, "ou bien on le lui laisse")
		C.advance(w3)
	var part := 0
	for g in 400:
		w.seed = 1000 + g
		if not En.rival(w, j, libres[1]).is_empty():
			part += 1
	w.seed = 31
	_verifier(part > 80 and part < 160, "à travers 400 parties, le même terrain est convoité %d fois" % part)
	print("Une petite voiture sobre et une grande routière")
	for cas in [["citadine", "2t", "sim", 4200], ["citadine", "4s", "std", 5200], ["berline", "6", "luxe", 14000]]:
		var sp := E.make_spec(cas[0], cas[1] if D.ENGINES.has(cas[1]) else D.ENGINES.keys()[-1], cas[2] if D.FINISHES.has(cas[2]) else D.FINISHES.keys()[0], [], [], "moderne")
		var m: T.Model = j.active_models()[0]
		var garde := [m.spec, m.price]
		m.spec = sp
		m.price = float(cas[3])
		for t in [24, 60]:
			w.t = t
			var o := []
			for x in Ex.pays():
				var c1 := Ex.commandes_pays(w, j, x, 1.0)
				o.append("%s %d" % [x["cle"], c1.get(m, 0.0)])
			print("    %s %s %d F en %d : %s" % [sp.label(), cas[2], cas[3], w.year(), ", ".join(o)])
		m.spec = garde[0]
		m.price = garde[1]
	w.t = 40
	print("La gamme")
	j.cash = 9000000.0
	for b in ["citadine", "break", "coupe", "utilitaire"]:
		for i in 6:
			if j.in_dev().is_empty():
				break
			C.advance(w)
		var rr := C.execute(w, j, {"cmd": "design_model", "name": "X" + b, "body": b, "engine": "4s", "finish": "std", "price": 8000})
		_verifier(rr["ok"] and rr["data"]["replaces"] == null if rr.has("data") else rr["ok"], "%s : %s" % [b, rr["message"]])
	for i in 5:
		C.advance(w)
	_verifier(j.active_models().size() == 5, "cinq voitures au catalogue, une par carrosserie")
	print("TOUT BON" if echecs == 0 else "%d ÉCHEC(S)" % echecs)
	quit(echecs)
