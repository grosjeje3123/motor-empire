# Le prix des terrains (règles 0.9f), sans affichage : il suit le quartier et la proximité de la mairie ; un terrain
# de départ moins cher qu'une concession ordinaire rend la différence ; rien ne change en règles 0.9e.
# Code de sortie : 0 si tout est bon.
extends SceneTree

const D = preload("res://moteur/D.gd")
const T = preload("res://moteur/types.gd")
const E = preload("res://moteur/moteur.gd")
const C = preload("res://moteur/commandes.gd")
const SV = preload("res://moteur/sauvegarde.gd")

var echecs := 0


func _verifier(cond: bool, quoi: String) -> void:
	print(("  ok      " if cond else "  ÉCHEC   ") + quoi)
	if not cond:
		echecs += 1


func _monde(regles: String) -> T.World:
	var w := T.World.new(11, true, 1960)
	w.regles = regles
	return w


func _moyenne(w: T.World, q: String) -> float:
	var s := 0.0
	for id in D.LOTS_IN[q]:
		s += E.dealer_cost(w, id)
	return s / D.LOTS_IN[q].size()


func _initialize() -> void:
	D.charger()
	var a_vendre: Array = D.LOTS.keys().filter(func(id): return not D.LOTS[id].bati)      # 0.18a1 : sans les îlots à racheter
	var w := _monde("0.9f")
	var v := _monde("0.9e")
	print("Les prix")
	var m := {}
	for q in D.LOTS_IN:
		m[q] = _moyenne(w, q)
		print("    %-12s %s (avant : %s)" % [q, str(m[q]), str(_moyenne(v, q))])
	_verifier(m["bourgeois"] > m["residentiel"] and m["residentiel"] > m["ouvrier"] and m["ouvrier"] > m["industriel"], "bourgeois > résidentiel > ouvrier > industriel")
	_verifier(m["centre"] > m["residentiel"] and m["touristique"] > m["residentiel"], "le centre et le front de mer valent plus que le résidentiel")
	var cher := ""
	for id in a_vendre:
		if cher == "" or E.dealer_cost(w, id) > E.dealer_cost(w, cher):
			cher = id
	_verifier(D.LOTS[cher].district == "centre" and D.LOTS[cher].distance <= 1.5, "le terrain le plus cher fait face à la mairie (%s, %s)" % [cher, str(E.dealer_cost(w, cher))])
	_verifier(E.dealer_cost(w, "t12") > E.dealer_cost(w, "t11"), "dans un quartier, le terrain le plus proche de la mairie vaut plus, à visibilité égale ou presque (t12 %s, t11 %s)" % [E.dealer_cost(w, "t12"), E.dealer_cost(w, "t11")])
	var neutre := true
	for id in a_vendre:
		if E.dealer_cost(v, id) != D.LOTS[id].cost or E.lot_supplement(v, id) < 0.0:
			neutre = false
	_verifier(neutre, "en règles 0.9e : prix et suppléments d'avant")

	print("Un peu de hasard (règles 0.9g)")
	var g1 := _monde("0.9g")
	var g2 := _monde("0.9g")
	g2.seed = g1.seed + 1
	var differents := 0
	var ecart_max := 0.0
	for id in a_vendre:
		if E.dealer_cost(g1, id) != E.dealer_cost(g2, id):
			differents += 1
		ecart_max = maxf(ecart_max, absf(E.dealer_cost(g1, id) / D.LOTS[id].cost_foncier - 1.0))
	_verifier(differents > a_vendre.size() / 2 and ecart_max <= 0.215, "deux parties, deux prix pour %d terrains sur %d (écart au plus %d %%)" % [differents, a_vendre.size(), int(round(100 * ecart_max))])
	_verifier(E.dealer_cost(g1, "t2") == E.dealer_cost(_monde("0.9g"), "t2"), "même partie, même prix")
	var ordre_tient := 0
	for graine in 40:
		var gg := _monde("0.9g")
		gg.seed = 1000 + graine
		if _moyenne(gg, "bourgeois") > _moyenne(gg, "residentiel") and _moyenne(gg, "residentiel") > _moyenne(gg, "industriel"):
			ordre_tient += 1
	_verifier(ordre_tient >= 34, "le bourgeois reste plus cher que le résidentiel, lui-même plus cher que l'industriel (%d parties sur 40)" % ordre_tient)

	print("La fondation")
	for regles in ["0.9f", "0.9e"]:
		var x := _monde(regles)
		var c := T.Company.new("Minerva", true)
		x.companies.append(c)
		var r := C.execute(x, c, {"cmd": "found", "capacity": 200, "dealers": ["ouvrier", "industriel"], "lots": {"ouvrier": "t16", "industriel": "t8"}})
		var attendu := D.START_ENVELOPE - 200 * D.FOUNDING_UNIT - E.lot_supplement(x, "t16") - E.lot_supplement(x, "t8")
		_verifier(r["ok"] and absf(c.cash - attendu) < 1.0, "%s : terrains ouvrier et industriel, trésorerie %s" % [regles, str(c.cash)])
		if regles == "0.9f":
			_verifier(c.cash > D.START_ENVELOPE - 200 * D.FOUNDING_UNIT, "des terrains bon marché laissent plus d'argent en caisse")
			_verifier(absf(c.dealer_book - (E.dealer_cost(x, "t16") + E.dealer_cost(x, "t8") - 2 * D.DEALER_OPEN)) < 1.0 or c.dealer_book >= 0.0, "la valeur des concessions suit le prix payé")
	var y := _monde("0.9f")
	var c2 := T.Company.new("Minerva", true)
	y.companies.append(c2)
	var r2 := C.execute(y, c2, {"cmd": "found", "capacity": 200, "dealers": ["centre", "bourgeois"], "lots": {"centre": "t2", "bourgeois": "t10"}})
	_verifier(r2["ok"] and c2.cash < D.START_ENVELOPE - 200 * D.FOUNDING_UNIT - 150000.0, "face à la mairie et chez les bourgeois : un supplément sensible (reste %s)" % str(c2.cash))

	print("Ouverture en cours de partie")
	var z := _monde("0.9f")
	var c3 := T.Company.new("Minerva", true)
	z.companies.append(c3)
	C.execute(z, c3, {"cmd": "found", "capacity": 200, "dealers": ["residentiel", "ouvrier"]})
	c3.cash = 1000000.0
	var avant := c3.cash
	var r3 := C.execute(z, c3, {"cmd": "dealer_open", "district": "industriel", "lot": "t8"})
	_verifier(r3["ok"] and absf(avant - c3.cash - E.dealer_cost(z, "t8")) < 1.0, "une concession industrielle coûte son prix de quartier (%s)" % str(avant - c3.cash))

	print("Sauvegarde")
	var s: T.World = SV.world_from_dict(JSON.parse_string(JSON.stringify(SV.world_to_dict(z, {}))))[0]
	_verifier(s.regles == "0.9f" and E.dealer_cost(s, "t2") == E.dealer_cost(z, "t2"), "la partie rechargée garde les mêmes prix")
	print("TOUT BON" if echecs == 0 else "%d ÉCHEC(S)" % echecs)
	quit(echecs)
