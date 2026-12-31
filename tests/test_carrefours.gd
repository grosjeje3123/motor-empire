# 0.15a6 : les grandes décisions (moteur/carrefours.gd) — Suez, Mai 68, la sécurité, le choc pétrolier.
#   godot --headless --path . --script res://tests/test_carrefours.gd
extends SceneTree
const IA = preload("res://moteur/ia.gd")
const E = preload("res://moteur/moteur.gd")
const C = preload("res://moteur/commandes.gd")
const D = preload("res://moteur/D.gd")
const T = preload("res://moteur/types.gd")
const Cf = preload("res://moteur/carrefours.gd")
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
	return w


func _a(t: int, cle: String, choix: String, n: int, fin := 1975) -> Array:
	var w := _partie(true, 300, "berline", fin)
	var j: T.Company = w.companies[0]
	j.cash = 6000000.0
	w.t = t
	E.update_events(w)
	var rep := {}
	if choix != "":
		rep = C.execute(w, j, {"cmd": "carrefour", "choix": choix})
	for i in n:
		C.advance(w)
	return [w, j, rep]


func _initialize() -> void:
	D.charger()
	print("Les dates")
	var dates := Cf.liste().map(func(x): return [x["cle"], 1950 + int(x["t"]) / 4, int(x["t"]) % 4 + 1])
	_verifier(dates == [["suez", 1956, 4], ["mai68", 1968, 2], ["securite", 1970, 1], ["petrole", 1973, 4],
			["autoroute", 1961, 2], ["rallye", 1966, 1], ["os", 1971, 2], ["credit", 1974, 3], ["jubile", 1975, 2]], str(dates))     # 0.17a1 : neuf
	var bien := true
	for f in Cf.liste():
		bien = bien and f["options"].size() == 3 and not Cf.option(f["cle"], f["defaut"]).is_empty()
		for k in f["ia"]:
			bien = bien and not Cf.option(f["cle"], f["ia"][k]).is_empty()
	_verifier(bien, "trois conduites à chaque fois ; celles des concurrents et celle par défaut existent")
	var w0 := _partie(false, 300, "berline", 1975)
	w0.t = 73
	_verifier(Cf.du_moment(w0, w0.companies[0]).is_empty() and not C.execute(w0, w0.companies[0], {"cmd": "carrefour", "choix": "nuit"})["ok"], "une partie d'avant n'en a pas")
	print("Mai 68")
	var a := _a(73, "mai68", "nuit", 1)
	var b := _a(73, "mai68", "grenelle", 1)
	var c := _a(73, "mai68", "ferme", 1)
	var w: T.World = a[0]
	_verifier(a[2]["ok"] and int(a[1].models[0].last["prod"]) >= int(b[1].models[0].last["prod"]), "négocier tout de suite : %d voitures sorties, contre %d à qui attend" % [int(a[1].models[0].last["prod"]), int(b[1].models[0].last["prod"])])
	_verifier(E.greve_generale(b[0], b[1]) == 1.0 and a[1].cf["salaire"] == 1.09 and not a[1].cf.has("greve"), "la grève passée, il en reste les salaires (+9 %)")
	var spec: T.Spec = a[1].models[0].spec
	_verifier(E.unit_cost(spec, a[1], w, 0) > E.unit_cost(spec, b[1], b[0], 0) and E.unit_cost(spec, b[1], b[0], 0) > E.unit_cost(spec, c[1], c[0], 0), "la voiture coûte plus cher à qui a le plus cédé")
	_verifier(c[1].cf.get("capacite", 1.0) == 0.7 and c[1].reputation < a[1].reputation - 5.0, "qui n'a rien cédé tourne à 70 % et y laisse sa réputation")
	C.advance(c[0])
	C.advance(c[0])
	_verifier(not c[1].cf.has("capacite"), "… jusqu'à l'automne")
	var mo: T.Company = w.companies[1]
	_verifier(mo.carrefours.get("mai68", "") == "ferme" and w.companies[2].carrefours.get("mai68", "") == "nuit" and w.news.any(func(x): return x.begins_with("Montclair : ")), "Montclair tient bon, Adler signe : c'est dans les nouvelles")
	_verifier(not C.execute(w, a[1], {"cmd": "carrefour", "choix": "ferme"})["ok"], "on ne choisit qu'une fois, et seulement ce trimestre-là")
	print("Sans réponse")
	var d := _a(73, "mai68", "", 1)
	_verifier(d[1].carrefours == {"mai68": "grenelle"} and d[0].news.any(func(x): return "n'a rien décidé" in x), "la conduite par défaut s'applique, et on le dit")
	print("La sécurité et le choc pétrolier")
	var e := _a(80, "securite", "tout", 0)
	var f := _a(80, "securite", "rond", 0)
	_verifier(E.effective_fiab(e[1].models[0].spec, e[1], 8) == E.effective_fiab(f[1].models[0].spec, f[1], 8) + 3.0 and E.unit_cost(spec, e[1], e[0], 0) > E.unit_cost(spec, f[1], f[0], 0) + 80.0, "tout équiper : fiabilité +3, chaque voiture coûte plus cher")
	_verifier(D.psum(E.forecast(e[0], e[1])[0].values()) > D.psum(E.forecast(f[0], f[1])[0].values()), "et se vend mieux que chez qui fait le dos rond")
	var g := _a(95, "petrole", "sobres", 0)
	var cout: float = g[2]["cost"]
	_verifier(cout > 700000.0 and absf(g[1].spend["carrefour"] - cout) < 1.0, "des moteurs sobres : %d F" % int(cout))
	var eco0: float = E.scores(spec, g[1], g[0])["eco"]
	C.advance(g[0])
	_verifier(absf(g[1].last["carrefour"] - cout) < 1.0, "payés dans les comptes du trimestre")
	C.advance(g[0])
	_verifier(E.scores(spec, g[1], g[0])["eco"] > eco0 + 6.0, "six mois plus tard, l'économie monte (%d → %d)" % [int(eco0), int(E.scores(spec, g[1], g[0])["eco"])])
	var h := _a(95, "petrole", "partiel", 0)
	var k := _a(95, "petrole", "brader", 0)
	_verifier(E.frais_usine(h[0], h[1]) < E.frais_usine(k[0], k[1]) * 0.61 and D.psum(E.forecast(k[0], k[1])[0].values()) > D.psum(E.forecast(h[0], h[1])[0].values()) * 1.1, "le ralenti coûte 40 % de moins ; brader vend davantage")
	print("La sauvegarde")
	var lu: Array = SV.world_from_dict(JSON.parse_string(JSON.stringify(SV.world_to_dict(a[0]))))
	_verifier(lu[0] != null and lu[0].companies[0].carrefours == {"mai68": "nuit"} and lu[0].companies[0].cf == a[1].cf, "les choix se retrouvent, et ce qu'ils pèsent aussi")
	print("TOUT BON" if echecs == 0 else "%d ÉCHEC(S)" % echecs)
	quit(echecs)
