# Les projets de départ et les plans d'usine (0.14a1 : sortis de l'écran de conception pour être mesurés sans
# interface, tests/diag_ouvertures.gd). Rien ici ne touche au moteur : ce sont des prévisions, faites avec les
# mêmes fonctions que lui.
extends RefCounted

const D = preload("res://moteur/D.gd")
const T = preload("res://moteur/types.gd")
const E = preload("res://moteur/moteur.gd")
const Fmt = preload("res://moteur/fmt.gd")


## Ce que donnerait chaque taille d'usine avec la voiture dessinée, et celle que le directeur d'usine conseille (le
## meilleur résultat une fois la voiture rodée ; à égalité, la plus petite). {"plans": [...], "conseil": plan}
static func plans_usine(w: T.World, c: T.Company, spec: T.Spec, au_prix: float) -> Dictionary:
	var marge := au_prix * (1 - D.SALES_RATE) - E.unit_cost(spec, c, w) - E.warranty_cost(spec, c)
	var debut: float = E.forecast(w, c, null, null, [[spec, au_prix]], [], 0)[0].get("x0", 0.0)
	var rode: float = E.forecast(w, c, null, null, [[spec, au_prix]])[0].get("x0", 0.0)
	var dev := spec.dev_cost(w.t)
	var plans := []
	var conseil := {}
	for tier in D.FACTORY_TIERS:
		var cap: int = tier[1]
		var fixes: float = E.fixed_charges_at(w, c, cap) + minf(dev, dev / D.DEV_AMORT_Q)
		var pl := {"nom": tier[0], "cap": cap, "usage": tier[2], "fixes": fixes, "debut": debut, "rode": rode, "marge": marge, "dev": dev,
				"ventes1": minf(debut, cap), "net1": minf(debut, cap) * marge - fixes, "net_rode": minf(rode, cap) * marge - fixes,
				"caisse": c.cash + c.factory_book - cap * D.FOUNDING_UNIT - dev}
		plans.append(pl)
		if conseil.is_empty() or pl["net_rode"] > conseil["net_rode"] + 1.0:
			conseil = pl
	return {"plans": plans, "conseil": conseil}


## 0.10a24 (audits) : deux projets de départ, pour que le premier choix soit celui du joueur. Le premier a le meilleur
## résultat une fois rodé, usine conseillée comprise. Le second est la meilleure autre carrosserie qui fait mieux que
## lui sur un point au moins — plus de clients, ou moins d'argent engagé — et jamais une fausse alternative : s'il
## n'y en a pas, un seul projet est proposé. Chaque projet : {"ligne" (de l'étude), "plan" (usine conseillée), "mot",
## "equilibre" (0.14a1 : le résultat rodé est positif)}.
## 0.14a1 (audit de la 0.13a1) : le premier projet n'est plus dit « le plus rentable » quand il perd de l'argent.
static func projets_depart(w: T.World, c: T.Company, etude: Array, ligne: String) -> Array:
	var tous := []
	for r in etude:
		var spec := E.make_spec(r["body"], r["engine"], r["finish"], D.ordered_options(r["options"]), c.passive_techs(), ligne if w.lignes_actives() else "")
		tous.append({"ligne": r, "plan": plans_usine(w, c, spec, float(r["price"]))["conseil"], "mot": "", "equilibre": false})
	if tous.is_empty():
		return []
	tous.sort_custom(func(a, b): return a["plan"]["net_rode"] > b["plan"]["net_rode"])
	for x in tous:
		x["equilibre"] = x["plan"]["net_rode"] >= 0.0
	var premier: Dictionary = tous[0]
	premier["mot"] = "Meilleur résultat estimé après rodage" if premier["equilibre"] else "Aucun projet proposé à l'équilibre : celui-ci perd le moins"
	var second := {}
	for x in tous.slice(1):
		var plus_de_clients: bool = x["plan"]["rode"] > premier["plan"]["rode"] * 1.15
		var moins_de_mise: bool = x["plan"]["caisse"] > premier["plan"]["caisse"] + 50000.0
		var sacrifice: float = premier["plan"]["net_rode"] - x["plan"]["net_rode"]
		if not (plus_de_clients or moins_de_mise) or sacrifice > 80000.0:      # trop cher payé : ce ne serait pas un vrai choix
			continue
		if second.is_empty() or x["plan"]["net_rode"] > second["plan"]["net_rode"]:
			x["mot"] = (("Plus de clients : %d ventes de plus" % int(round(x["plan"]["rode"] - premier["plan"]["rode"]))) if plus_de_clients \
					else ("Moins d'argent engagé : %s de plus en caisse" % Fmt.money(x["plan"]["caisse"] - premier["plan"]["caisse"]))) \
					+ ", pour %s de moins par trimestre" % Fmt.money(sacrifice)
			second = x
	return [premier, second] if not second.is_empty() else [premier]


## 0.16a4 : pourquoi une étude se rembourserait mal, en une phrase, ou "" si elle se rembourse avant la fin de la partie.
static func doute(w, dev: float, gain: float) -> String:
	if gain <= 0.0:
		return "Cette voiture ne rapporterait rien de plus que votre gamme actuelle."
	var n := int(ceil(dev / gain))
	var reste: int = w.end_t - w.t - D.DEV_QUARTERS
	if n > reste:
		return "Il faudrait %d trimestres pour la rembourser, et il en restera %d à sa sortie." % [n, maxi(0, reste)]
	return ""
