# L'enveloppe au maire (règles 0.9g), sans affichage : terrains et loyers moins chers pendant un an, une fois par an,
# scandale possible (amende, réputation, fin de la faveur), et en moyenne ce que rapporte l'enveloppe.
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


func _monde(regles: String, graine := 11) -> Array:
	var w := T.World.new(graine, true, 1960)
	w.regles = regles
	var c := T.Company.new("Minerva", false)
	w.companies.append(c)
	C.execute(w, c, {"cmd": "found", "capacity": 200, "dealers": ["residentiel", "ouvrier"]})
	C.execute(w, c, {"cmd": "design_model", "name": "Familiale", "body": "break", "engine": "4s", "finish": "eco", "price": 6040, "immediate": true})
	c.cash += 2000000.0
	return [w, c]


func _initialize() -> void:
	D.charger()
	var x := _monde("0.9f")
	_verifier(not C.execute(x[0], x[1], {"cmd": "bribe"})["ok"], "en règles 0.9f : pas d'enveloppe")
	var m := _monde("0.9g")
	var w: T.World = m[0]
	var c: T.Company = m[1]
	var prix0 := E.prix_terrain(w, c, "t10")
	var frais0 := D.psum(E.frais_concessions(w, c))
	var r := C.execute(w, c, {"cmd": "bribe"})
	_verifier(r["ok"] and E.en_faveur(w, c), "enveloppe acceptée")
	_verifier(E.prix_terrain(w, c, "t10") < prix0 * 0.85 and D.psum(E.frais_concessions(w, c)) < frais0 * 0.8, "terrain bourgeois %s → %s, loyers allégés" % [str(prix0), str(E.prix_terrain(w, c, "t10"))])
	_verifier(not C.execute(w, c, {"cmd": "bribe"})["ok"], "pas deux enveloppes dans l'année")
	var cash0 := c.cash
	var r2 := C.execute(w, c, {"cmd": "dealer_open", "district": "bourgeois", "lot": "t10"})
	_verifier(r2["ok"] and absf(cash0 - c.cash - E.prix_terrain(w, c, "t10")) < 1.0, "la concession bourgeoise s'ouvre au prix du maire")
	var s: T.World = SV.world_from_dict(JSON.parse_string(JSON.stringify(SV.world_to_dict(w, {}))))[0]
	_verifier(E.en_faveur(s, s.companies[0]), "la faveur survit à la sauvegarde")
	print("Scandales")
	var scandales := 0
	var essais := 40
	for g in essais:
		var mm := _monde("0.9g", 100 + g)
		var ww: T.World = mm[0]
		var cc: T.Company = mm[1]
		C.execute(ww, cc, {"cmd": "bribe"})
		var vu := false
		for i in 4:
			C.advance(ww)
			for n in ww.news:
				if "SCANDALE" in String(n):
					vu = true
			ww.news.clear()
		if vu:
			scandales += 1
			if scandales == 1:
				_verifier(not E.en_faveur(ww, cc) and cc.reputation < 50.0 + 1.0, "après le scandale, la faveur s'arrête")
	var attendu := 1.0 - pow(1.0 - float(D.POT_DE_VIN["scandale"]), 4)
	_verifier(scandales > 0 and scandales < essais, "%d scandales sur %d enveloppes (attendu vers %d)" % [scandales, essais, int(round(attendu * essais))])
	print("TOUT BON" if echecs == 0 else "%d ÉCHEC(S)" % echecs)
	quit(echecs)
