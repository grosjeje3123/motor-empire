# 0.15a4 : l'ouverture des concurrents est tirée au sort à chaque nouvelle partie (IA.setup_ai, regles_010.depart).
#   godot --headless --path . --script res://tests/test_ouvertures.gd
extends SceneTree
const IA = preload("res://moteur/ia.gd")
const E = preload("res://moteur/moteur.gd")
const D = preload("res://moteur/D.gd")

var echecs := 0


func _verifier(cond: bool, quoi: String) -> void:
	print(("  ok      " if cond else "  ÉCHEC   ") + quoi)
	if not cond:
		echecs += 1


func _ouverture(w) -> String:
	var l := []
	for c in w.companies:
		l.append("%s %s %s %s" % [c.name, c.models[0].spec.label(), c.models[0].price, str(c.lots)])
	return " | ".join(l)


func _initialize() -> void:
	D.charger()
	var a = IA.new_world(41, false, null, false, 1960, true, "0.10", 1.0, 1.0, "hasard")
	var b = IA.new_world(41, false, null, false, 1960, true, "0.10", 1.0, 1.0, "hasard")
	var c = IA.new_world(41, false, null, false, 1960, true, "0.10", 1.0, 1.0, a.visage)
	_verifier(_ouverture(a) == _ouverture(b), "la même graine redonne la même ouverture")
	_verifier(_ouverture(a) == _ouverture(c), "la même ville choisie par son nom aussi (la fondation peut se refaire)")
	_verifier(a.rng.state == IA.new_world(41, false, null, false, 1960, true, "0.10").rng.state, "le tirage ne prend rien au hasard de la partie")
	var r1 = IA.new_world(41, false, null, false, 1960, true, "0.10")
	var r2 = IA.new_world(977, false, null, false, 1960, true, "0.10")
	var memes := true
	for i in r1.companies.size():
		memes = memes and r1.companies[i].dealers == r2.companies[i].dealers and r1.companies[i].models[0].spec.label() == r2.companies[i].models[0].spec.label()
	_verifier(memes, "sans visage de ville (parties de référence), quartiers et voitures ne varient pas")
	var vus := {}
	var corps := {"Montclair": {}, "Adler": {}}
	var sains := true
	for g in 24:
		var w = IA.new_world(100 + g * 37, false, null, false, 1960, true, "0.10", 1.0, 1.0, "notables")
		vus[_ouverture(w)] = true
		var pris := {}
		for e in w.companies:
			corps[e.name][e.models[0].spec.body] = true
			sains = sains and e.dealers.size() == 2 and e.lots.size() == 2 and e.cash > 0 and E.forecast(w, e)[1] > 0
			for q in e.lots:
				sains = sains and not pris.has(e.lots[q])
				pris[e.lots[q]] = true
	_verifier(vus.size() >= 12, "dans une même ville, %d ouvertures différentes sur 24 parties" % vus.size())
	_verifier(corps["Montclair"].size() >= 2 and corps["Adler"].size() >= 2, "les premières voitures changent : %s ; %s" % [corps["Montclair"].keys(), corps["Adler"].keys()])
	_verifier(sains, "toutes tiennent la route : deux terrains à soi, de l'argent en caisse, des ventes rentables")
	print("TOUT BON" if echecs == 0 else "%d ÉCHEC(S)" % echecs)
	quit(echecs)
