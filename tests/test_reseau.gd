# Concessions gérées une par une (règles 0.9b), sans affichage : hall limité, modèles sur catalogue, remise locale,
# agrandissement, hall automatique ou tenu à la main, bilan par concession, sauvegarde ; les concurrents agrandissent
# aussi ; rien de tout cela en règles 0.9. Code de sortie : 0 si tout est bon.
extends SceneTree

const D = preload("res://moteur/D.gd")
const T = preload("res://moteur/types.gd")
const E = preload("res://moteur/moteur.gd")
const C = preload("res://moteur/commandes.gd")
const R = preload("res://moteur/reseau.gd")
const IA = preload("res://moteur/ia.gd")
const SV = preload("res://moteur/sauvegarde.gd")

var echecs := 0


func _verifier(cond: bool, quoi: String) -> void:
	print(("  ok      " if cond else "  ÉCHEC   ") + quoi)
	if not cond:
		echecs += 1


## Deux constructeurs, deux concessions chacun. `gamme` : nombre de modèles de Minerva (1 à 3).
func _monde(regles := "0.9b", gamme := 3) -> T.World:
	var w := T.World.new(11, true, 1960)
	w.regles = regles
	for nom in ["Minerva", "Rival"]:
		var c := T.Company.new(nom, false)
		w.companies.append(c)
		C.execute(w, c, {"cmd": "found", "capacity": 300, "dealers": ["residentiel", "bourgeois"]})
		C.execute(w, c, {"cmd": "design_model", "name": "Familiale", "body": "break", "engine": "4s", "finish": "eco",
				"price": 6040 if nom == "Minerva" else 5540, "immediate": true})
	var p: T.Company = w.companies[0]
	p.cash += 3000000.0
	var etudes := []
	if gamme >= 2:
		etudes.append({"cmd": "design_model", "name": "Puce", "body": "citadine", "engine": "bi", "finish": "eco", "price": 3900})
	if gamme >= 3:
		etudes.append({"cmd": "design_model", "name": "Grand Large", "body": "berline", "engine": "4m", "finish": "luxe", "price": 11500})
	for etude in etudes:
		var r := C.execute(w, p, etude)
		if not r["ok"]:
			print("  étude refusée : ", r["message"])
		for i in 5:                            # le temps que l'étude aboutisse
			C.advance(w)
	if etudes.is_empty():
		C.advance(w)
	w.offres.clear()
	w.news.clear()
	return w


func _total(f: Array) -> float:
	return D.psum(f[0].values())


func _unites(f: Array, nom: String) -> float:
	for m in f[0]:
		if m is T.Model and m.name == nom:
			return f[0][m]
	return 0.0


func _initialize() -> void:
	D.charger()
	var P: Dictionary = D.RESEAU
	print("Halls")
	var w := _monde()
	var p: T.Company = w.companies[0]
	var bon := p.halls.size() == 2
	for k in p.halls:
		var h: Dictionary = p.halls[k]
		bon = bon and h["auto"] and int(h["places"]) == R.places_base(p, k) and h["vitrine"].size() == mini(int(h["places"]), 3) and float(h["remise"]) == 0.0
	_verifier(bon, "une concession, un hall : %d ou %d places selon le terrain, tenu automatiquement, sans remise" % [int(P["places"]), int(P["places_vitrine"])])
	var k2 := ""
	for k in E.dealer_keys(p):
		if int(p.halls[k]["places"]) == 2:
			k2 = k
	_verifier(k2 != "", "au moins un hall de deux places pour trois modèles (%s)" % k2)
	var rang: Array = R.classement(w, p, k2)
	_verifier(p.halls[k2]["vitrine"] == [rang[0].name, rang[1].name], "le hall automatique expose les deux modèles les plus demandés par ses acheteurs (%s)" % ", ".join(p.halls[k2]["vitrine"]))
	var servis := R.quartiers(p, k2)
	_verifier(not servis.is_empty() and E.desservant(p, D.DISTRICT[k2]) == k2, "la concession sert son quartier et %d en tout" % servis.size())

	print("Sur catalogue")
	var absent: String = rang[2].name
	var avant := E.forecast(w, p)
	var rangs := {}
	for i in p.models.size():
		rangs[p.models[i].name] = i
	var r := C.execute(w, p, {"cmd": "set_showroom", "district": k2, "models": [rangs[absent], rangs[rang[0].name]]})
	var apres := E.forecast(w, p)
	_verifier(r["ok"] and not p.halls[k2]["auto"] and p.halls[k2]["vitrine"] == [absent, rang[0].name], "hall tenu à la main : %s" % r["message"])
	_verifier(_unites(apres, absent) > _unites(avant, absent) * 1.05 and _unites(apres, rang[1].name) < _unites(avant, rang[1].name) * 0.98,
			"exposé, %s se vend mieux (%.1f au lieu de %.1f) ; sorti du hall, %s se vend moins (%.1f au lieu de %.1f)" % [absent, _unites(apres, absent),
			_unites(avant, absent), rang[1].name, _unites(apres, rang[1].name), _unites(avant, rang[1].name)])
	_verifier(_total(apres) <= _total(avant) + 1e-6, "le choix automatique vendait au moins autant (%.1f contre %.1f)" % [_total(avant), _total(apres)])
	_verifier(not C.execute(w, p, {"cmd": "set_showroom", "district": k2, "models": [0, 1, 2]})["ok"]
			and not C.execute(w, p, {"cmd": "set_showroom", "district": k2, "models": [0, 0]})["ok"]
			and not C.execute(w, p, {"cmd": "set_showroom", "district": k2, "models": [9]})["ok"]
			and not C.execute(w, p, {"cmd": "set_showroom", "district": "ouvrier", "models": [0]})["ok"], "refusés : trop de modèles, doublon, modèle inconnu, quartier sans concession")
	C.advance(w)
	_verifier(p.halls[k2]["vitrine"] == [absent, rang[0].name], "le hall tenu à la main ne bouge pas d'un trimestre à l'autre")
	C.execute(w, p, {"cmd": "retire", "model": rangs[absent]})
	_verifier(not p.halls[k2]["vitrine"].has(absent), "un modèle retiré quitte le hall")
	r = C.execute(w, p, {"cmd": "set_showroom", "district": k2})
	_verifier(r["ok"] and p.halls[k2]["auto"] and p.halls[k2]["vitrine"].size() == 2, "retour à l'automatique : %s" % r["message"])

	print("Remise locale")
	w = _monde()
	p = w.companies[0]
	avant = E.forecast(w, p)
	_verifier(not C.execute(w, p, {"cmd": "set_discount", "district": k2, "rate": 0.07})["ok"] and not C.execute(w, p, {"cmd": "set_discount", "district": "ouvrier", "rate": 0.05})["ok"],
			"refusés : taux hors barème, quartier sans concession")
	var e := R.effet(w, p, k2, {"remise": 0.08})
	var photo := JSON.stringify(p.halls)
	e = R.effet(w, p, k2, {"remise": 0.08})
	_verifier(JSON.stringify(p.halls) == photo and float(p.halls[k2]["remise"]) == 0.0, "chiffrer une remise ne la décide pas")
	var tenu: Dictionary = p.halls[k2]
	R.effet(w, p, k2, {"places": 4})
	_verifier(is_same(tenu, p.halls[k2]) and int(tenu["places"]) == 2, "ni ne remplace le hall : qui le tient en main le garde")
	r = C.execute(w, p, {"cmd": "set_discount", "district": k2, "rate": 0.08})
	apres = E.forecast(w, p)
	_verifier(r["ok"] and _total(apres) > _total(avant) and absf((_total(apres) - _total(avant)) - float(e["ventes"])) < 1e-6 and absf((apres[1] - avant[1]) - float(e["marge"])) < 1e-3,
			"8 %% de remise : %+.1f voitures et %+.0f de marge au trimestre, comme annoncé" % [float(e["ventes"]), float(e["marge"])])
	C.advance(w)
	var plein := 0.0
	var encaisse := 0.0
	var remise_vue := false
	for m in p.active_models():
		plein += int(m.last["sold"]) * m.price
		encaisse += int(m.last["sold"]) * m.price * (1.0 - float(m.last.get("remise", 0.0)))
		remise_vue = remise_vue or float(m.last.get("remise", 0.0)) > 0.0
	_verifier(remise_vue and absf(float(p.last["revenue"]) - encaisse) < 1.0 and encaisse < plein - 1.0, "la recette est encaissée remise déduite (%.0f au lieu de %.0f)" % [encaisse, plein])
	var autre := ""
	for k in E.dealer_keys(p):
		if k != k2:
			autre = k
	var b2 := R.bilan(w, p, k2)
	var b1 := R.bilan(w, p, autre)
	var vendus := 0
	for m in p.active_models():
		vendus += int(m.last["sold"])
	_verifier(b2["total"] > 0 and b1["total"] > 0 and b1["total"] + b2["total"] <= vendus + 1.0 and b1["total"] + b2["total"] > 0.8 * vendus,
			"bilan par concession : %.0f et %.0f voitures sur %d vendues ; résultat %.0f et %.0f" % [b2["total"], b1["total"], vendus, b2["resultat"], b1["resultat"]])
	_verifier(absf(b2["resultat"] - (b2["marge"] - b2["frais"])) < 1e-6 and b2["frais"] > 0, "résultat d'une concession : marge de ses ventes moins ses frais fixes")
	r = C.execute(w, p, {"cmd": "set_discount", "district": k2, "rate": 0})
	_verifier(r["ok"] and float(p.halls[k2]["remise"]) == 0.0, r["message"])

	print("Agrandissement")
	var cout := R.cout_agrandir(w, p, k2)
	var caisse := p.cash
	var immo := p.dealer_book
	e = R.effet(w, p, k2, {"places": 3})
	r = C.execute(w, p, {"cmd": "enlarge_hall", "district": k2})
	_verifier(r["ok"] and int(p.halls[k2]["places"]) == 3 and absf(caisse - p.cash - cout) < 1e-6 and absf(p.dealer_book - immo - cout) < 1e-6 and cout >= float(P["agrandir"][0]),
			"%s (immobilisé avec la concession)" % r["message"])
	_verifier(p.halls[k2]["vitrine"].size() == 3 and float(e["ventes"]) > 0, "le troisième modèle entre au hall : %+.1f voitures au trimestre, comme annoncé" % float(e["ventes"]))
	var n := 0
	while C.execute(w, p, {"cmd": "enlarge_hall", "district": k2})["ok"]:
		n += 1
	_verifier(int(p.halls[k2]["places"]) == int(P["places_max"]) and n == int(P["places_max"]) - 3, "le hall plafonne à %d places" % int(P["places_max"]))
	p.cash = 1000.0
	_verifier(not C.execute(w, p, {"cmd": "enlarge_hall", "district": autre})["ok"], "refusé sans trésorerie")
	p.cash = 2000000.0

	print("Une remise se sait moins qu'un prix affiché")
	var wv := _monde()
	var pv: T.Company = wv.companies[0]
	for k in E.dealer_keys(pv):
		C.execute(wv, pv, {"cmd": "set_discount", "district": k, "rate": 0.1})
	var remise := _total(E.forecast(wv, pv))
	for k in E.dealer_keys(pv):
		C.execute(wv, pv, {"cmd": "set_discount", "district": k, "rate": 0})
	var sans := _total(E.forecast(wv, pv))
	var prix := {}
	for m in pv.active_models():
		prix[m] = m.price * 0.9
	var baisse := _total(E.forecast(wv, pv, prix))
	_verifier(remise > sans and baisse > remise, "10 %% de remise partout : %.1f voitures, contre %.1f sans remise et %.1f avec des prix affichés 10 %% plus bas" % [remise, sans, baisse])

	print("Sauvegarde et fermeture")
	C.execute(w, p, {"cmd": "set_discount", "district": k2, "rate": 0.05})
	var w2: T.World = SV.world_from_dict(JSON.parse_string(JSON.stringify(SV.world_to_dict(w, {}))))[0]
	var p2: T.Company = w2.companies[0]
	_verifier(w2.regles == "0.9b" and JSON.stringify(p2.halls) == JSON.stringify(p.halls), "la sauvegarde garde les règles 0.9b et les halls")
	_verifier(absf(E.forecast(w2, p2)[1] - E.forecast(w, p)[1]) < 1e-6, "même prévision après reprise")
	r = C.execute(w, p, {"cmd": "dealer_close", "district": k2})
	_verifier(r["ok"] and not p.halls.has(k2), "une concession fermée n'a plus de hall")

	print("Sans rien régler")
	var a := _monde("0.9", 2)
	var b := _monde("0.9b", 2)
	for i in 8:
		C.advance(a)
		C.advance(b)
	_verifier(absf(a.companies[0].value() - b.companies[0].value()) < 0.01 and absf(a.companies[1].value() - b.companies[1].value()) < 0.01,
			"gamme qui tient dans les halls, aucune remise : mêmes comptes qu'en règles 0.9 (%.2f)" % b.companies[0].value())
	_verifier(a.companies[0].halls.is_empty() and not C.execute(a, a.companies[0], {"cmd": "set_discount", "district": "bourgeois", "rate": 0.05})["ok"]
			and not C.execute(a, a.companies[0], {"cmd": "enlarge_hall", "district": "bourgeois"})["ok"]
			and not C.execute(a, a.companies[0], {"cmd": "set_showroom", "district": "bourgeois"})["ok"], "règles 0.9 : ni hall, ni remise, ni agrandissement")
	a = _monde("0.9", 3)
	b = _monde("0.9b", 3)
	for i in 4:
		C.advance(a)
		C.advance(b)
	_verifier(b.companies[0].units_hist[-1] < a.companies[0].units_hist[-1], "trois modèles pour deux places : on vend moins qu'en 0.9 (%d voitures contre %d au dernier trimestre)" % [
			int(b.companies[0].units_hist[-1]), int(a.companies[0].units_hist[-1])])

	print("Concurrents")
	var agrandis := 0
	var remises := 0
	var tenus := true
	for g in 4:
		var wi := IA.new_world(700 + g, false, "Généraliste", false, 1962, true, "0.9b", 1.0, 0.93)
		while wi.t < wi.end_t:
			C.advance(wi)
			wi.news.clear()
		for c in wi.active():
			for k in E.dealer_keys(c):
				var h: Dictionary = c.halls.get(k, {})
				tenus = tenus and not h.is_empty() and h["auto"] and h["vitrine"].size() <= int(h["places"]) and int(h["places"]) <= int(P["places_max"]) and P["remises"].has(float(h["remise"]))
				if not h.is_empty() and int(h["places"]) > R.places_base(c, k):
					agrandis += 1
				if not h.is_empty() and float(h["remise"]) > 0.0:
					remises += 1
	_verifier(tenus, "en 4 parties automatiques : halls tenus, jamais plus de modèles que de places, remises au barème")
	_verifier(remises > 0, "les constructeurs accordent des remises là où la prévision les dit rentables (%d concessions en fin de partie)" % remises)
	_verifier(agrandis > 0, "les constructeurs agrandissent leurs halls quand la gamme s'étoffe (%d halls agrandis)" % agrandis)

	print("TOUT BON" if echecs == 0 else "%d ÉCHEC(S)" % echecs)
	quit(1 if echecs else 0)
