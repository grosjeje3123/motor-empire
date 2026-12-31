# 0.17a1, sans affichage : la chronique de 1961 à 1975 (jeu complet, parties neuves), ses effets, les cinq décisions
# ajoutées, la réclame à la télévision, et rien de tout cela ailleurs. Code de sortie : 0 si tout est bon.
extends SceneTree

const D = preload("res://moteur/D.gd")
const T = preload("res://moteur/types.gd")
const E = preload("res://moteur/moteur.gd")
const C = preload("res://moteur/commandes.gd")
const Cf = preload("res://moteur/carrefours.gd")
const Ex = preload("res://moteur/export.gd")
const Bq = preload("res://moteur/banques.gd")
const IA = preload("res://moteur/ia.gd")
const SV = preload("res://moteur/sauvegarde.gd")

var echecs := 0


func _verifier(cond: bool, quoi: String) -> void:
	print(("  ok      " if cond else "  ÉCHEC   ") + quoi)
	if not cond:
		echecs += 1


func _monde(fin := 1975, neuve := true, regles := "0.10") -> T.World:
	var w = IA.new_world(11, true, null, false, fin, true, regles, 1.0, 1.0, "")
	w.chaine = neuve
	var c := T.Company.new("Minerva", false)
	w.companies.insert(0, c)
	for ks in [["residentiel", "bourgeois"], ["residentiel", "ouvrier"], ["ouvrier", "centre"], ["bourgeois", "touristique"]]:      # selon ce que les concurrents ont pris
		if C.execute(w, c, {"cmd": "found", "capacity": 300, "dealers": ks})["ok"]:
			break
	C.execute(w, c, {"cmd": "design_model", "name": "Familiale", "body": "break", "engine": "4s", "finish": "eco", "price": 6040, "immediate": true})
	c.cash += 6000000.0
	return w


func _au(w: T.World, t: int) -> T.World:
	w.t = t
	w.news.clear()
	E.update_events(w)
	return w


func _initialize() -> void:
	D.charger()
	var w := _monde()
	var c: T.Company = w.companies[0]
	print("Le calendrier")
	var manque := []
	for an in range(1950, 1976):
		var a := D.qidx(an, 1)
		if not E.chroniques(w).any(func(h): return h[0] >= a and h[0] < a + 4 and h[7] != "") and not D.HISTORY.any(func(h): return h[0] >= a and h[0] < a + 4) \
				and not Cf.liste().any(func(f): return int(f["t"]) >= a and int(f["t"]) < a + 4):
			manque.append(an)
	_verifier(w.suite_active() and manque.is_empty(), "chaque année de 1950 à 1975 a son événement ou sa décision (manquent : %s)" % str(manque))
	var sans_texte := []
	var Ev = load("res://jeu/evenements.gd")
	for h in D.CHRONIQUE_SUITE:
		if h[7] != "" and not Ev.TEXTES.has(h[4]):
			sans_texte.append(h[4])
	_verifier(sans_texte.is_empty(), "chaque événement titré a sa page de journal (%s)" % str(sans_texte))
	_verifier(Ev.tous(w).size() > Ev.tous(_monde(1960)).size() + 10, "le journal raconte la suite dans le jeu complet seulement")
	var ailleurs := true
	for v in [_monde(1960), _monde(1975, false)]:
		for t in range(44, 104):
			v.t = t
			ailleurs = ailleurs and E.chronique(v, "perf") == 1.0 and E.chronique(v, "taux") == 1.0 and E.decors(v).all(func(d): return not d in ["foraine", "rallye", "flamme", "lune", "pietonne", "defile"])
	_verifier(ailleurs, "la démonstration et les parties d'avant n'en voient rien")

	print("Les effets")
	var d: D.District = D.DISTRICT["bourgeois"]
	var rapide: T.Spec = c.active_models()[0].spec
	_au(w, 45)
	var avec := E.utility_base(rapide, c, d, w)
	var garde: Dictionary = w.chron.duplicate()
	w.chron.erase("perf")
	var sans := E.utility_base(rapide, c, d, w)
	w.chron = garde
	_verifier(E.chronique(w, "perf") == 1.15 and avec > sans and w.news.any(func(n): return "autoroute" in n), "1961 : l'autoroute donne du poids aux performances (%.4f → %.4f)" % [sans, avec])
	_au(w, 61)
	_verifier(E.chronique(w, "utilite") == 1.15 and E.chronique(w, "perf") == 1.0, "1965 : la campagne donne du poids au côté pratique")
	_au(w, 52)
	_verifier(E.decors(w).has("grand_froid") and absf(w.demand - 0.93 * 1.07) < 1e-9, "1963 : l'hiver du siècle, dans une année de croissance")
	c.export["belgique"] = {"noto": 1.0, "vendues": 0, "marge": 0.0}
	_au(w, 78)
	var avant: float = D.psum(Ex.attendues(w, c).values())
	_au(w, 79)
	var apres: float = D.psum(Ex.attendues(w, c).values())
	_verifier(E.chronique(w, "change") == 0.89 and apres > avant * 1.02, "fin 1969 : le franc dévalué, plus de commandes en Belgique (%.1f → %.1f)" % [avant, apres])
	c.export.clear()
	var b: Dictionary = Bq.liste()[0]
	_au(w, 97)
	var t0 := Bq.taux(w, b)
	_au(w, 98)
	_verifier(absf(Bq.taux(w, b) - 1.4 * t0) < 1e-9 and absf(E.chronique(w, "taux") - 1.4) < 1e-9, "été 1974 : le crédit coûte 40 % de plus")
	_au(w, 85)
	_verifier(absf(w.strike - 0.85) < 1e-9 and E.decors(w).has("greve"), "printemps 1971 : les chaînes débrayent")
	_au(w, 95)
	_verifier(E.decors(w).has("rationnement") and not w.news.has(""), "fin 1973 : rues vides, sans annonce muette")
	for x in [["foraine", 49], ["rallye", 64], ["flamme", 72], ["lune", 78], ["pietonne", 89], ["pietonne", 103], ["defile", 101]]:
		_au(w, x[1])
		_verifier(E.decors(w).has(x[0]), "décor « %s » en %s" % [x[0], w.date()])

	print("Les décisions")
	for cle in ["autoroute", "rallye", "os", "credit", "jubile"]:
		var f := Cf.fiche(cle)
		var bon := true
		for o in f["options"]:
			var v := _au(_monde(), int(f["t"]))
			var j: T.Company = v.companies[0]
			var rep := j.reputation
			var r := C.execute(v, j, {"cmd": "carrefour", "choix": o["cle"]})
			var prix := Cf.cout(v, j, o)
			bon = bon and r["ok"] and j.carrefours.get(cle, "") == o["cle"] and absf(float(j.spend.get("carrefour", 0.0)) - prix) < 1.0
			if o.has("reputation"):
				bon = bon and absf(j.reputation - clampf(rep + float(o["reputation"]), 0, 100)) < 1e-6
			for e in o["effets"]:
				if int(e.get("de", 0)) == 0:
					bon = bon and j.cf.has(e["quoi"])
		_verifier(bon, "« %s » : trois conduites, prix payé, effets posés" % f["titre"])
	var v1 := _au(_monde(), 45)
	var j1: T.Company = v1.companies[0]
	var note: float = E.scores(j1.active_models()[0].spec, j1, v1)["perf"]
	C.execute(v1, j1, {"cmd": "carrefour", "choix": "allonge"})
	_verifier(absf(E.scores(j1.active_models()[0].spec, j1, v1)["perf"] - minf(100.0, note + 6.0)) < 1e-6, "la gamme gagne six points de performances")
	var imp := T.Company.new("Kessler", true)
	imp.capacity = 200
	imp.ai_mem = {"importateur": true, "venu": "kessler"}
	_au(w, 101)
	_verifier(Cf.du_moment(w, imp).is_empty() and Cf.du_moment(w, c).get("cle", "") == "jubile", "les vingt-cinq ans ne concernent pas un importateur")

	print("La télévision")
	var w2 := _au(_monde(), 74)
	var c2: T.Company = w2.companies[0]
	var tot := C.execute(w2, c2, {"cmd": "campaign_start", "type": "television", "duree": 4})
	_verifier(not tot["ok"] and "octobre 1968" in String(tot["message"]), "refusée avant octobre 1968 (%s)" % tot["message"])
	_au(w2, 75)
	var f0: Array = E.forecast(w2, c2)
	var oui := C.execute(w2, c2, {"cmd": "campaign_start", "type": "television", "duree": 4})
	_verifier(oui["ok"] and E.cout_campagnes(c2) == 110000.0 and D.psum(E.forecast(w2, c2)[0].values()) > D.psum(f0[0].values()), "ouverte ensuite : 110 000 F par trimestre, des ventes en plus")
	var non := C.execute(_au(_monde(1975, false), 75), _monde(1975, false).companies[0], {"cmd": "campaign_start", "type": "television", "duree": 1})
	_verifier(not non["ok"], "inconnue des parties d'avant")
	var lu: Array = SV.world_from_dict(JSON.parse_string(SV.texte(w2)))
	var w3: T.World = lu[0]
	_verifier(w3 != null and w3.companies[0].campagnes.size() == 1 and w3.companies[0].campagnes[0]["type"] == "television" and w3.suite_active(), "la campagne et la chronique survivent à la sauvegarde")
	var riche: T.Company = w2.companies[1]
	riche.cash = 5000000.0
	for m in riche.active_models():
		m.price *= 1.0
	IA._tele(w2, riche, riche.ai_mem)
	var gain: float = 0.0
	if riche.campagnes.is_empty():
		riche.campagnes.append({"type": "television", "cible": "", "reste": 1})
		var haut: float = E.forecast(w2, riche)[1]
		riche.campagnes.clear()
		gain = haut - E.forecast(w2, riche)[1]
	_verifier(not riche.campagnes.is_empty() or gain < 1.1 * 110000.0, "un concurrent n'y va que si elle se paie (gain %d F)" % int(gain))
	print("TOUT BON" if echecs == 0 else "%d ÉCHEC(S)" % echecs)
	quit(echecs)
