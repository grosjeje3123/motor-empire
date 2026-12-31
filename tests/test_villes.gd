# 0.18a1, sans affichage : la réserve de villes (terrains, usines en périphérie, quantités à 20 % près), la ville retenue par
# la partie et la sauvegarde, et le rachat d'un îlot de maisons. Code de sortie : 0 si tout est bon.
extends SceneTree

const D = preload("res://moteur/D.gd")
const T = preload("res://moteur/types.gd")
const E = preload("res://moteur/moteur.gd")
const C = preload("res://moteur/commandes.gd")
const En = preload("res://moteur/encheres.gd")
const IA = preload("res://moteur/ia.gd")
const SV = preload("res://moteur/sauvegarde.gd")

var echecs := 0


func _verifier(cond: bool, quoi: String) -> void:
	print(("  ok      " if cond else "  ÉCHEC   ") + quoi)
	if not cond:
		echecs += 1


func _monde(ville := "", neuve := true) -> T.World:
	var w = IA.new_world(11, false, null, false, 1975, true, "0.10", 1.0, 1.0, "hasard", ville)
	w.chaine = neuve
	var c := T.Company.new("Minerva", false)
	w.companies.insert(0, c)
	var k := []
	for d in D.DISTRICTS:
		if k.size() < 2 and not E.free_lots(w, d.key).is_empty():
			k.append(d.key)
	var r: Dictionary = C.execute(w, c, {"cmd": "found", "capacity": 300, "dealers": k})
	if not r["ok"]:
		print("  fondation refusée : ", r)
	C.execute(w, c, {"cmd": "design_model", "name": "Familiale", "body": "break", "engine": "4s", "finish": "eco", "price": 6040, "immediate": true})
	c.cash += 6000000.0
	return w


func _initialize() -> void:
	D.charger()
	print("La réserve de villes")
	var paysages := {}
	var fautes := []
	var ref := {}
	for cle in D.VILLES:
		var v: Dictionary = D.VILLES[cle]
		paysages[v["paysage"]] = paysages.get(v["paysage"], 0) + 1
		var carte = JSON.parse_string(FileAccess.get_file_as_string(D.fichier_ville(cle)))
		if not carte is Dictionary:
			fautes.append("%s : illisible" % cle)
			continue
		var urbain := {}
		var cases := {}
		for a in carte["ilots"] + carte["terrains"]:
			if a.get("famille", "") == "campagne":
				continue
			for x in int(a["l"]):
				for y in int(a["h"]):
					urbain[Vector2i(int(a["i"]) + x, int(a["j"]) + y)] = true
					cases[a["quartier"]] = cases.get(a["quartier"], 0) + 1
		if cle == "officielle":
			ref = cases
		var usages := {}
		var lots := {}
		for t in carte["terrains"]:
			usages[t["usage"]] = usages.get(t["usage"], 0) + 1
			if t["usage"] == "concession":
				lots[t["quartier"]] = lots.get(t["quartier"], 0) + 1
				continue
			var bord := 0
			for x in int(t["l"]):
				for y in int(t["h"]):
					for n in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
						if not urbain.has(Vector2i(int(t["i"]) + x, int(t["j"]) + y) + n):
							bord += 1
			if bord < 2 and cle != "officielle":
				fautes.append("%s : %s n'est pas en périphérie" % [cle, t["usage"]])
		for u in ["usine_joueur", "usine_rival", "usine_rival_2"]:
			if usages.get(u, 0) != 1:
				fautes.append("%s : %s" % [cle, u])
		if usages["concession"] < 17 or usages["concession"] > 20:
			fautes.append("%s : %d terrains" % [cle, usages["concession"]])
		for q in D.DISTRICT:
			if lots.get(q, 0) < 2:
				fautes.append("%s : %d terrain(s) %s" % [cle, lots.get(q, 0), q])
			if ref.has(q) and absf(float(cases.get(q, 0)) / ref[q] - 1.0) > 0.2001:
				fautes.append("%s : quartier %s hors des 20 %%" % [cle, q])
			if absf(float(v["parts"][q]) - float(cases.get(q, 0)) / ref[q]) > 0.002:
				fautes.append("%s : part %s" % [cle, q])
		if v["rachetables"].size() < 40:
			fautes.append("%s : %d îlots à racheter" % [cle, v["rachetables"].size()])
	_verifier(int(paysages.get("cote", 0)) >= 21 and int(paysages.get("riviere", 0)) >= 10 and int(paysages.get("interieur", 0)) >= 10 and fautes.is_empty(), "%s ; chacune a ses trois usines en périphérie, 17 à 20 terrains, des quartiers à 20 %% près (%s)" % [str(paysages), str(fautes.slice(0, 6))])
	var noms := {}
	for cle in D.VILLES:
		noms[D.VILLES[cle]["nom"]] = true
	_verifier(noms.size() == D.VILLES.size(), "chaque ville a son nom")

	print("Les mots d'une ville sans mer (0.18a2)")
	D.charger_ville("cote_01")
	var annonces := func() -> Array:
		return (D.HISTORY + D.CHRONIQUE + D.CHRONIQUE_SUITE).map(func(h): return h[3])
	var cote: Array = annonces.call()
	for cle in ["riviere_01", "interieur_01"]:
		D.charger_ville(cle)
		var la: Array = annonces.call()
		_verifier(la != cote and not " ".join(la).contains("front de mer") and not " ".join(la).contains("bord de la mer") and not " ".join(la).contains("la plage") \
				and not str(D.REGLES_010["chaine"]["sites"]).contains("la Mer"), "%s : ni front de mer, ni plage dans les annonces" % D.VILLES[cle]["nom"])
	D.charger_ville("")
	_verifier(annonces.call() == cote and str(D.REGLES_010["chaine"]["sites"]).contains("la Mer"), "de retour sur la côte, les textes d'avant")

	print("La ville d'une partie")
	var w0 := _monde()
	var orig := D.LOTS_IN.duplicate(true)
	_verifier(w0.ville == "" and D.VILLE == "" and D.LOTS_IN.values().reduce(func(s, l): return s + l.size(), 0) == 18, "sans rien demander : la ville d'origine et ses 18 terrains")
	var w := _monde("cote_03")
	var c: T.Company = w.companies[0]
	_verifier(w.ville == "cote_03" and D.VILLE == "cote_03" and D.LOTS_IN != orig, "la partie est dans %s, avec ses terrains à elle" % D.VILLES["cote_03"]["nom"])
	var total := 0.0
	var base := 0.0
	for d in D.DISTRICTS:
		total += d.buyers0 * float(w.clienteles[d.key][0])
		base += d.buyers0
	_verifier(absf(total / base - 1.0) < 0.004, "les acheteurs suivent les maisons, leur nombre total ne change pas (%.3f)" % (total / base))
	_verifier(w.companies.all(func(x): return x.dealers.all(func(q): return D.LOTS.has(x.lots[q]) and D.LOTS[x.lots[q]].district == q)), "chacun s'y est installé sur de vrais terrains")

	print("Racheter un îlot de maisons")
	var q := ""
	for d in D.DISTRICTS:
		if not c.dealers.has(d.key) and not E.rachetables(w, d.key).is_empty():
			q = d.key
	_verifier(w.t == 0 and q == "", "rien à racheter au premier trimestre")
	C.advance(w)
	for d in D.DISTRICTS:
		if q == "" and not c.dealers.has(d.key) and not E.rachetables(w, d.key).is_empty():
			q = d.key
	var ids := E.rachetables(w, q)
	var id: String = ids[0]
	_verifier(ids.size() >= 3 and not E.free_lots(w, q).has(id) and E.a_raser(w, id), "%d îlots à racheter dans le quartier %s, à part des terrains à vendre" % [ids.size(), q])
	var terrain: float = roundf(D.LOTS[id].cost_foncier * E.alea_terrain(w, id) / 1000.0) * 1000.0
	var prix := E.prix_terrain(w, c, id)
	_verifier(prix > terrain * 1.4 and prix < terrain * 2.2, "il coûte plus cher qu'un terrain nu au même endroit (%d F contre %d)" % [int(prix), int(terrain)])
	_verifier(En.rival(w, c, id).is_empty(), "personne ne surenchérit sur des maisons")
	var caisse := c.cash
	c.cash = prix - 1.0
	_verifier(not C.execute(w, c, {"cmd": "dealer_open", "district": q, "lot": id})["ok"] and w.rases.is_empty(), "refusé sans l'argent, et rien n'est rasé")
	c.cash = caisse
	var livre := c.dealer_book
	var r: Dictionary = C.execute(w, c, {"cmd": "dealer_open", "district": q, "lot": id})
	_verifier(r["ok"] and r.get("rachat", false) and is_equal_approx(c.cash, caisse - prix) and is_equal_approx(c.dealer_book, livre + prix) and w.rases == [id], "payé, au bilan, rasé (%s)" % r["message"])
	_verifier(not c.dealers.has(q) and E.lot_owner(w, id) == c, "la concession n'ouvre pas encore, l'îlot est à nous")
	_verifier(not C.execute(w, c, {"cmd": "dealer_open", "district": q, "lot": ids[1]})["ok"], "une démolition à la fois")
	var doc: Dictionary = JSON.parse_string(JSON.stringify(SV.world_to_dict(w)))
	D.charger_ville("")
	var lu: Array = SV.world_from_dict(doc)
	var w2: T.World = lu[0]
	_verifier(w2 != null and w2.ville == "cote_03" and D.VILLE == "cote_03" and w2.rases == [id] and w2.companies[0].rachats == [{"q": q, "lot": id}], "la sauvegarde retient la ville, l'îlot rasé et le chantier")
	C.advance(w)
	_verifier(c.dealers.has(q) and c.lots[q] == id and c.rachats.is_empty(), "au trimestre suivant, la concession est ouverte")
	_verifier(w.news.any(func(x): return "là où se dressaient des maisons" in x) or w.journal.any(func(x): return "là où se dressaient des maisons" in String(x[1])), "les nouvelles le disent")
	C.advance(w)
	_verifier(float(w.market.get(q, {}).get(c.name, 0.0)) > 0.0, "elle vend (%d voitures au quartier %s)" % [int(w.market[q].get(c.name, 0.0)), q])
	C.execute(w, c, {"cmd": "dealer_close", "district": q})
	_verifier(E.free_lots(w, q).has(id) and not E.rachetables(w, q).has(id) and not E.a_raser(w, id) and E.prix_terrain(w, c, id) < prix, "fermée, elle laisse un terrain à vendre, au prix d'un terrain")
	# dans un quartier où l'on est déjà : une deuxième concession
	var q1: String = c.dealers[0]
	var b: String = E.rachetables(w, q1)[0]
	r = C.execute(w, c, {"cmd": "dealer_open", "district": q1, "lot": b})
	C.advance(w)
	_verifier(r["ok"] and c.annexes.any(func(a): return a["lot"] == b), "dans un quartier où l'on est déjà, elle s'ajoute à la première")

	print("Les concurrents")
	var w3 := _monde("cote_05")
	var riche: T.Company = w3.companies[1]
	for d in D.DISTRICTS:          # plus rien à vendre nulle part : un tiers tient les terrains
		for l in E.free_lots(w3, d.key):
			w3.companies[0].annexes.append({"q": d.key, "lot": l})
	var fait := false
	for _i in 24:
		riche.cash = maxf(riche.cash, 9000000.0)
		C.advance(w3)
		if not w3.rases.is_empty():
			fait = true
	_verifier(fait and w3.companies.all(func(x): return x.dealers.all(func(k): return x.lots.has(k))), "quand un quartier n'a plus de terrain, un concurrent aisé y rachète un îlot (%s)" % str(w3.rases))

	print("Ailleurs, rien ne change")
	var w4 := _monde("", false)
	_verifier(E.rachetables(w4, "centre").is_empty(), "pas de rachat dans une ancienne partie")
	var d4: Dictionary = SV.world_to_dict(w4)["monde"]
	_verifier(not d4.has("ville") and not d4.has("rases") and D.LOTS_IN == orig, "sa sauvegarde n'a rien de plus, ses terrains sont ceux d'avant")
	_verifier(SV.world_from_dict({"format": SV.FORMAT, "version": 1, "jeu": "", "monde": _avec(SV.world_to_dict(w4)["monde"], "ville", "atlantide")})[0] == null, "une ville inconnue est refusée proprement")
	print("TOUT BON" if echecs == 0 else "%d ÉCHEC(S)" % echecs)
	quit(0 if echecs == 0 else 1)


func _avec(d: Dictionary, k: String, v) -> Dictionary:
	d[k] = v
	return JSON.parse_string(JSON.stringify(d))
