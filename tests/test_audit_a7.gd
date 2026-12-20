# Les quatre défauts de l'audit de la 0.9a7 (reproduits d'après ses scripts), corrigés en règles 0.9g : essai de presse
# au prix du trimestre terminé, débauchage sans recul, valeur d'une concession indépendante de l'ordre des fermetures,
# une seule modernisation d'outillage par trimestre.
extends SceneTree

const D = preload("res://moteur/D.gd")
const T = preload("res://moteur/types.gd")
const E = preload("res://moteur/moteur.gd")
const C = preload("res://moteur/commandes.gd")
const O = preload("res://moteur/offres.gd")
const SV = preload("res://moteur/sauvegarde.gd")

var echecs := 0


func _verifier(cond: bool, quoi: String) -> void:
	print(("  ok      " if cond else "  ÉCHEC   ") + quoi)
	if not cond:
		echecs += 1


func _initialize() -> void:
	D.charger()
	var w := T.World.new(1, true, 1960)
	w.regles = "0.9g"
	for nom in ["Minerva", "Rival"]:
		var c := T.Company.new(nom, false)
		w.companies.append(c)
		C.execute(w, c, {"cmd": "found", "capacity": 200, "dealers": ["residentiel", "bourgeois"]})
		C.execute(w, c, {"cmd": "design_model", "name": "Familiale", "body": "break", "engine": "4s", "finish": "eco", "price": 6040 if nom == "Minerva" else 5540, "immediate": true})
	C.advance(w)
	w.offres.clear()
	var depart := SV.world_to_dict(w, {}).duplicate(true)
	print("Essai de presse")
	var probas := []
	var deltas := []
	for prix in [6040, 5040, 1040]:
		var z: T.World = SV.world_from_dict(depart.duplicate(true))[0]
		var j: T.Company = z.companies[0]
		C.execute(z, j, {"cmd": "set_price", "model": 0, "price": prix})
		var e := O.permanente(z, j, "essai", "Familiale")
		var rep := j.reputation
		C.execute(z, j, {"cmd": "decide", "kind": "essai", "arg": "Familiale"})
		C.execute(z, j, {"cmd": "set_price", "model": 0, "price": 6040})
		probas.append(snappedf(float(e.get("proba", -1.0)), 0.0001))
		deltas.append(j.reputation - rep)
	_verifier(probas[0] == probas[1] and probas[1] == probas[2] and deltas[0] == deltas[1] and deltas[1] == deltas[2], "baisser le prix le temps de commander l'essai ne change ni les chances ni le verdict (%s, %s)" % [str(probas), str(deltas)])
	print("Fermetures")
	var valeurs := []
	for actions in [["dealer_close"], ["close_garage", "dealer_close"]]:
		var z: T.World = SV.world_from_dict(depart.duplicate(true))[0]
		var j: T.Company = z.companies[0]
		C.execute(z, j, {"cmd": "open_garage", "district": "residentiel"})
		for action in actions:
			C.execute(z, j, {"cmd": action, "district": "residentiel"})
		valeurs.append(j.value())
	_verifier(absf(valeurs[0] - valeurs[1]) < 1.0, "même valeur d'entreprise quel que soit l'ordre des fermetures (%s)" % str(valeurs))
	print("Terrains de prix différents")
	var z3: T.World = SV.world_from_dict(depart.duplicate(true))[0]
	var j3: T.Company = z3.companies[0]
	j3.cash += 2000000.0
	var cher := ""
	var bon := ""
	for q in ["centre", "touristique"]:
		var libres := E.free_lots(z3, q)
		if not libres.is_empty() and not j3.dealers.has(q):
			var r := C.execute(z3, j3, {"cmd": "dealer_open", "district": q, "lot": libres[0]})
			if r["ok"]:
				cher = q if cher == "" else cher
	for q in ["industriel", "ouvrier"]:
		var libres := E.free_lots(z3, q)
		if bon == "" and not libres.is_empty() and not j3.dealers.has(q):
			if C.execute(z3, j3, {"cmd": "dealer_open", "district": q, "lot": libres[0]})["ok"]:
				bon = q
	var prix_cher: float = j3.livre_lots.get(j3.lots.get(cher, ""), 0.0)
	var prix_bon: float = j3.livre_lots.get(j3.lots.get(bon, ""), 0.0)
	_verifier(cher != "" and bon != "" and prix_cher > prix_bon * 1.3, "deux terrains de prix différents (%s : %s, %s : %s)" % [cher, str(prix_cher), bon, str(prix_bon)])
	var livre_avant := j3.dealer_book
	var valeur_avant := j3.value()
	C.execute(z3, j3, {"cmd": "dealer_close", "district": cher})
	_verifier(absf((livre_avant - j3.dealer_book) - prix_cher) < 1.0 and absf((valeur_avant - j3.value()) - prix_cher) < 1.0, "fermer le terrain cher retire sa propre valeur (%s), pas la moyenne" % str(livre_avant - j3.dealer_book))
	var z4: T.World = SV.world_from_dict(SV.world_to_dict(z3, {}).duplicate(true))[0]
	_verifier(z4.companies[0].livre_lots == j3.livre_lots, "les valeurs des terrains passent la sauvegarde")
	C.advance(z4)
	var reste: float = z4.companies[0].livre_lots.get(z4.companies[0].lots.get(bon, ""), 0.0)
	_verifier(absf(reste - prix_bon * (1.0 - D.DEPREC_RATE)) < 1.0, "et s'amortissent comme le reste des concessions")
	print("Outillage")
	var z2: T.World = SV.world_from_dict(depart.duplicate(true))[0]
	var j2: T.Company = z2.companies[0]
	j2.cash += 3000000.0
	var oks := []
	for i in 3:
		oks.append(C.execute(z2, j2, {"cmd": "decide", "kind": "outillage"})["ok"])
	_verifier(oks == [true, false, false] and j2.outillage_n == 1, "une seule modernisation par trimestre (%s)" % str(oks))
	C.advance(z2)
	_verifier(C.execute(z2, j2, {"cmd": "decide", "kind": "outillage"})["ok"], "la suivante est possible au trimestre d'après")
	print("Débauchage")
	var trouve := false
	for tech in D.TECHS:
		if tech.year > 1950:
			continue
		for i in 100:
			var z: T.World = SV.world_from_dict(depart.duplicate(true))[0]
			z.seed = i
			var j: T.Company = z.companies[0]
			j.research = tech.key
			z.companies[1].research = tech.key
			var tt: Array = E.tech_terms(z, j, tech.key)
			for f in [0.94, 0.95, 0.99]:
				j.rd_progress[tech.key] = f * tt[1]
				var avant: float = j.rd_progress[tech.key]
				j.coups_mem.clear()
				var res := C.execute(z, j, {"cmd": "coup", "kind": "debauchage", "target": "Rival"})
				if res.get("reussi", false):
					trouve = true
					_verifier(j.rd_progress[tech.key] >= avant - 0.01, "débauchage réussi à %d %% : %s → %s, sans recul" % [int(f * 100), str(avant), str(j.rd_progress[tech.key])])
			if trouve:
				break
		break
	_verifier(trouve, "un débauchage réussi a été trouvé")
	print("TOUT BON" if echecs == 0 else "%d ÉCHEC(S)" % echecs)
	quit(echecs)
