# 0.15a5 : « L'usine » (moteur/usine.gd) — la chaîne et ses postes, le parc des voitures neuves, les autres usines.
#   godot --headless --path . --script res://tests/test_usine.gd
extends SceneTree
const IA = preload("res://moteur/ia.gd")
const E = preload("res://moteur/moteur.gd")
const C = preload("res://moteur/commandes.gd")
const D = preload("res://moteur/D.gd")
const T = preload("res://moteur/types.gd")
const Us = preload("res://moteur/usine.gd")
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


func _initialize() -> void:
	D.charger()
	print("Sans rien toucher, l'usine sort ce qu'elle sortait")
	var a := _partie(false)
	var b := _partie(true)
	var crises: Dictionary = D.REGLES_010["crises"]        # 0.18a3 : ni les essais d'endurance, qui se paient
	D.REGLES_010["crises"] = {}
	var salon: Dictionary = D.REGLES_010["salon"]          # 0.18a4 : ni le concours du Salon
	D.REGLES_010["salon"] = {}
	var essor: Dictionary = D.REGLES_010["essor"]          # 0.16a1 : les concurrents plus vifs n'ont rien à faire dans cette comparaison
	D.REGLES_010["essor"] = {}
	for t in 12:
		C.advance(a)
		C.advance(b)
	D.REGLES_010["essor"] = essor
	var ja: T.Company = a.companies[0]
	var jb: T.Company = b.companies[0]
	D.REGLES_010["crises"] = crises
	D.REGLES_010["salon"] = salon
	_verifier(ja.units_hist == jb.units_hist and absf(ja.cash - jb.cash) < 1.0 and ja.units_hist.size() == 12, "trois ans en automatique : mêmes ventes, même caisse que sans les règles (%d voitures)" % int(D.psum(jb.units_hist)))
	_verifier(not C.execute(a, ja, {"cmd": "parc_agrandir"})["ok"], "une partie d'avant garde son usine : les commandes nouvelles sont refusées")

	print("La chaîne")
	var w := _partie(true)
	var j: T.Company = w.companies[0]
	_verifier(absf(Us.rendement(w, j) - 1.0) < 1e-6 and Us.goulot(j) == -1, "réparties par le directeur, les équipes vont toutes du même pas")
	_verifier(C.execute(w, j, {"cmd": "chaine_equipes", "equipes": [10, 5, 5, 5, 5]})["ok"] and Us.rendement(w, j) < 0.95 and Us.goulot(j) >= 1, "dix équipes à l'emboutissage : les autres postes retiennent la chaîne (%d %%)" % int(round(100 * Us.rendement(w, j))))
	_verifier(not C.execute(w, j, {"cmd": "chaine_equipes", "equipes": [11, 5, 5, 5, 5]})["ok"] and not C.execute(w, j, {"cmd": "chaine_equipes", "equipes": [0, 7, 7, 8, 8]})["ok"], "ni trente et une équipes, ni un poste vide")
	var bons := 0
	for corps in D.BODIES.keys():
		var wc := _partie(true, 200, corps)
		var jc: T.Company = wc.companies[0]
		jc.equipes = Us.conseil(jc)
		var r: float = Us.rendement(wc, jc)
		print("            %s : %s, %d %%" % [corps, jc.equipes, int(round(100 * r))])
		bons += 1 if r > 0.97 and r < 1.09 else 0
	_verifier(bons == D.BODIES.size(), "bien réglée à la main, la chaîne vaut l'automatique ou un peu mieux, quelle que soit la voiture")
	j.equipes = []
	var c0: float = j.cash
	_verifier(C.execute(w, j, {"cmd": "chaine_machine", "poste": "peinture"})["ok"] and j.cash < c0 and Us.rendement(w, j) > 1.03 and not C.execute(w, j, {"cmd": "chaine_machine", "poste": "peinture"})["ok"], "une machine au poste de peinture : +%d %% (%d F), une seule fois" % [int(round(100 * Us.rendement(w, j) - 100)), int(c0 - j.cash)])
	for k in Us.POSTES:
		if not j.machines.has(k):
			j.machines.append(k)
	_verifier(Us.rendement(w, j) > 1.28 and Us.rendement(w, j) < 1.32, "les cinq machines : +30 %")
	var f0: float = E.effective_fiab(j.models[0].spec, j, 8)
	C.execute(w, j, {"cmd": "chaine_cadence", "cadence": "forcee"})
	_verifier(Us.rendement(w, j) > 1.4 and E.effective_fiab(j.models[0].spec, j, 8) == f0 - 3, "cadence forcée : 12 % de plus, 3 points de fiabilité en moins")
	C.execute(w, j, {"cmd": "chaine_cadence", "cadence": "douce"})
	_verifier(Us.rendement(w, j) < 1.2 and E.effective_fiab(j.models[0].spec, j, 8) == f0 + 2, "cadence soignée : 10 % de moins, 2 points de fiabilité en plus")

	print("Le parc des voitures neuves")
	w = _partie(true)
	j = w.companies[0]
	_verifier(Us.places_parc(w, j) == 80, "200 places d'usine, 80 places de parc")
	C.execute(w, j, {"cmd": "parc_agrandir"})
	_verifier(Us.places_parc(w, j) == 120, "un agrandissement : 120")
	j.parc_plus = 0
	C.execute(w, j, {"cmd": "set_production", "model": 0, "auto": false, "target": 200})
	j.models[0].price = 14000.0
	C.advance(w)
	C.advance(w)
	_verifier(int(j.last.get("trop", 0)) > 0 and float(j.last["trop_cout"]) > 0.0 and w.news.any(func(x): return "déborde" in x), "trop de voitures : %d dehors, %d F" % [int(j.last.get("trop", 0)), int(j.last.get("trop_cout", 0))])
	w = _partie(true, 300)
	j = w.companies[0]
	C.advance(w)
	var s0 := Us.stock_total(j)
	C.execute(w, j, {"cmd": "parc_garnir", "on": true})
	C.advance(w)
	C.advance(w)
	_verifier(Us.stock_total(j) > s0 and Us.stock_total(j) <= Us.places_parc(w, j) * 1.15, "« garnir le parc » : le stock monte (%d → %d) sans déborder de beaucoup (%d places)" % [s0, Us.stock_total(j), Us.places_parc(w, j)])

	print("Les autres usines")
	w = _partie(true)
	j = w.companies[0]
	_verifier(not C.execute(w, j, {"cmd": "usine_batir", "site": "corons", "places": 150})["ok"], "pas la première année")
	w.t = 10
	j.cash = 9000000.0
	var dv := Us.devis(w, j, "corons", 150, 0.1)
	var livre0: float = j.factory_book
	var rep: Dictionary = C.execute(w, j, {"cmd": "usine_batir", "site": "corons", "places": 150})
	_verifier(rep["ok"] and absf(j.cash - (9000000.0 - dv["cout"])) < 1.0 and j.capacity == 200 and absf(j.factory_book - livre0 - dv["cout"]) < 1.0, "Les Corons, 150 places : %d F, la capacité ne change pas pendant le chantier" % int(dv["cout"]))
	_verifier(not C.execute(w, j, {"cmd": "usine_batir", "site": "corons", "places": 150})["ok"], "un terrain ne sert qu'une fois")
	for t in 3:
		C.advance(w)
	_verifier(j.capacity == 350 and w.news.any(func(x): return "Les Corons" in x), "trois trimestres plus tard, 350 places")
	var cu0: float = E.unit_cost(j.models[0].spec, j, w, 0)
	C.execute(w, j, {"cmd": "usine_corps", "site": "corons", "corps": "berline"})
	_verifier(E.unit_cost(j.models[0].spec, j, w, 0) < cu0 * 0.97, "réservée à la berline, elle la fait moins cher (%d → %d F)" % [int(cu0), int(E.unit_cost(j.models[0].spec, j, w, 0))])
	var m2 := T.Model.new("Deux", E.make_spec("citadine", "4s", "eco", [], []), 5200.0, w.t)
	j.models.append(m2)
	C.execute(w, j, {"cmd": "set_production", "model": 0, "auto": false, "target": 100})
	C.execute(w, j, {"cmd": "set_production", "model": 1, "auto": false, "target": 400})
	C.advance(w)
	_verifier(int(j.models[0].last["prod"]) >= 99 and int(m2.last["prod"]) <= 200, "l'usine réservée ne fait pas les citadines : %d berlines, %d citadines (au plus 200)" % [int(j.models[0].last["prod"]), int(m2.last["prod"])])
	_verifier(E.frais_usine(w, j) > 350 * D.FACTORY_FIXED * E.wage(w.t) + 20000.0, "une direction de plus à payer")
	var cash1: float = j.cash
	_verifier(C.execute(w, j, {"cmd": "usine_vendre", "site": "corons"})["ok"] and j.capacity == 200 and j.cash > cash1 and j.sites.is_empty(), "revendue : 200 places, %d F" % int(j.cash - cash1))
	var dvp := Us.devis(w, j, "mer", 300, 0.6)
	_verifier(not dvp["possible"] and "préfecture" in dvp["raison"] and Us.devis(w, j, "terril", 300, 0.6)["possible"], "à 60 % des ventes de la ville, la préfecture refuse la Route de la Mer ; pas le Terril")

	print("Le concurrent et la sauvegarde")
	w = _partie(true, 200, "berline", 1975)
	j = w.companies[0]
	w.t = 50
	var mo: T.Company = w.companies[1]
	mo.cash = 9000000.0
	E.lancer_industrie(w, mo, "seconde")
	_verifier(mo.sites.size() == 1 and Us.occupant(w, mo.sites[0]["site"]) == mo and not E.industrie_termes(w, j, "seconde")["possible"], "la seconde usine de Montclair prend un des terrains de la carte (%s)" % mo.sites[0]["site"])
	var cap0: int = mo.capacity
	for t in 6:
		C.advance(w)
	_verifier(mo.capacity >= cap0 + 300 and mo.sites[0]["reste"] == 0, "elle ouvre, ses places ne sont comptées qu'une fois (%d → %d)" % [cap0, mo.capacity])
	j.equipes = [7, 6, 6, 6, 5]
	j.machines = ["soudure"]
	j.cadence = "douce"
	j.parc_plus = 2
	j.lisser = true
	j.sites = [{"site": "terril", "places": 300, "reste": 2, "corps": "berline", "part": 0.5}]
	var doc: Dictionary = JSON.parse_string(JSON.stringify(SV.world_to_dict(w)))
	var lu: Array = SV.world_from_dict(doc)
	_verifier(lu[0] != null, "la partie se relit" + ("" if lu[0] != null else " : " + str(lu[1])))
	if lu[0] != null:
		var k: T.Company = lu[0].companies[0]
		_verifier(lu[0].chaine and k.equipes == j.equipes and k.machines == j.machines and k.cadence == "douce" and k.parc_plus == 2 and k.lisser and k.sites == j.sites
				and lu[0].companies[1].sites == mo.sites, "l'usine se retrouve telle quelle")
	print("TOUT BON" if echecs == 0 else "%d ÉCHEC(S)" % echecs)
	quit(echecs)
