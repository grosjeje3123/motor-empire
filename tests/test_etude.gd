# Étude de marché (audit 0.7a5, P1) : la recette affichée (et appliquée) doit être celle dont la marge est
# annoncée, à un prix que l'écran Conception reconnaît comme le plus rentable. Pour chaque couple de quartiers de fondation et chaque carrosserie, on recalcule le gain de la
# recette locale avec la prévision du moteur (E.forecast) sur le réseau réel, et celui de la recette
# « tous quartiers » sur un réseau complet. Code de sortie 1 en cas d'écart.
extends SceneTree

const D = preload("res://moteur/D.gd")
const T = preload("res://moteur/types.gd")
const E = preload("res://moteur/moteur.gd")
const IA = preload("res://moteur/ia.gd")
const C = preload("res://moteur/commandes.gd")

const TOLERANCE := 0.01   # écart relatif admis entre le gain annoncé et la prévision (arrondis du moteur)


func _gain(w: T.World, c: T.Company, rec: Dictionary, reseau) -> float:
	var spec := E.make_spec(rec["body"], rec["engine"], rec["finish"], rec["options"], c.passive_techs())
	var removed = E.replaced_by(c, spec.body)
	var avec: float = E.forecast(w, c, null, reseau, [[spec, rec["price"]]], [removed] if removed != null else [])[1]
	var sans: float = E.forecast(w, c, null, reseau)[1]
	return avec - sans


func _initialize() -> void:
	D.charger()
	var keys := []
	for d in D.DISTRICTS:
		keys.append(d.key)
	var lignes := 0
	var fautes := 0
	var pire := 0.0
	for pair in D.combinations(keys, 2):
		var w := IA.new_world(7, false, null, false, 1960, true, "0.7")
		var c := T.Company.new("Minerva", false)
		c.cost_mult = float(D.DIFFICULTES["normal"]["cout_joueur"])
		w.companies.insert(0, c)
		var r := C.execute(w, c, {"cmd": "found", "capacity": 200, "dealers": pair})
		if not r["ok"]:
			print("fondation refusée %s : %s" % [str(pair), r["message"]])
			continue
		var et := C.execute(w, c, {"cmd": "market_study", "free": true})
		for row in et["rows"]:
			lignes += 1
			var loc := {"body": row["body"], "engine": row["engine"], "finish": row["finish"], "options": row["options"], "price": row["price"]}
			var g_loc := _gain(w, c, loc, null)
			# le prix conseillé est celui que proposerait l'écran Conception (« le prix le plus rentable »)
			var sp := E.make_spec(row["body"], row["engine"], row["finish"], row["options"], c.passive_techs())
			var rem = E.replaced_by(c, sp.body)
			var bp: Array = E.best_price(w, c, sp, null, [rem] if rem != null else [], row["price"])
			if absf(bp[0] - row["price"]) > 0.5:
				fautes += 1
				print("  PRIX %s %s : conseillé %.0f, écran Conception %.0f" % [str(pair), row["body"], row["price"], bp[0]])
			var tous: Dictionary = row["projet_tous"].duplicate()
			tous["body"] = row["body"]
			var g_tous := _gain(w, c, tous, keys)
			for x in [[row["gain_here"], g_loc, "local"], [tous["gain"], g_tous, "tous"]]:
				var ecart: float = absf(x[0] - x[1]) / maxf(absf(x[1]), 1000.0)
				pire = maxf(pire, ecart)
				if ecart > TOLERANCE:
					fautes += 1
					if fautes <= 8:
						print("  ÉCART %s %s %s : annoncé %.0f, prévision %.0f" % [str(pair), row["body"], x[2], x[0], x[1]])
	print("%d lignes, %d écarts au-delà de %.0f %% (pire %.2f %%) : %s" % [lignes, fautes, TOLERANCE * 100, pire * 100, "TOUT BON" if fautes == 0 else "ÉCHEC"])
	quit(0 if fautes == 0 and lignes > 0 else 1)
