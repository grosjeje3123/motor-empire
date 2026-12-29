# 0.16a5 : ce que vaut chaque carrosserie comme première voiture, dans chaque ville, sur les deux meilleurs quartiers pour
# elle : résultat rodé, ventes, usine conseillée, prix. Prévisions seulement (jeu/projets.gd), sans jouer.
#   godot --headless --path . --script res://tests/diag_carrosseries.gd -- <graines,…>
extends SceneTree
const E = preload("res://moteur/moteur.gd")
const C = preload("res://moteur/commandes.gd")
const D = preload("res://moteur/D.gd")
const Projets = preload("res://jeu/projets.gd")


func _initialize() -> void:
	_essai.call_deferred()


func _essai() -> void:
	var jeu = root.get_node("Jeu")
	var cles: Array = D.DISTRICTS.map(func(d): return d.key)
	var visages: Array = D.REGLES_010["visages"]["liste"].map(func(x): return x["cle"])
	var tot := {}
	for g in OS.get_cmdline_user_args()[0].split(","):
		for vis in visages:
			if vis == "":
				continue
			var mieux := {}
			for i in cles.size():
				for k in range(i + 1, cles.size()):
					jeu.nouvelle_partie("Minerva", int(g), vis)
					var w = jeu.world
					var j = jeu.joueur
					var paire := [cles[i], cles[k]]
					if paire.any(func(q): return E.free_lots(w, q).is_empty()):
						continue
					if not C.execute(w, j, {"cmd": "found", "capacity": 200, "dealers": paire, "lots": {cles[i]: E.free_lots(w, cles[i])[0], cles[k]: E.free_lots(w, cles[k])[0]}})["ok"]:
						continue
					for r in C.execute(w, j, {"cmd": "market_study", "free": true})["rows"]:
						var spec = E.make_spec(r["body"], r["engine"], r["finish"], D.ordered_options(r["options"]), j.passive_techs(), "a")
						var pl: Dictionary = Projets.plans_usine(w, j, spec, float(r["price"]))["conseil"]
						if not mieux.has(r["body"]) or pl["net_rode"] > mieux[r["body"]][0]:
							mieux[r["body"]] = [pl["net_rode"], pl["rode"], pl["cap"], r["price"], r["engine"], r["finish"], "+".join(paire)]
			for b in mieux:
				var m: Array = mieux[b]
				print("%-12s %-11s %8d F  %4d ventes  usine %4d  prix %6d  %s %s  %s" % [vis, b, int(m[0]), int(m[1]), m[2], int(m[3]), m[4], m[5], m[6]])
				tot[b] = tot.get(b, []) + [m[0]]
	for b in tot:
		print("MOYENNE %-11s %8d F" % [b, int(D.psum(tot[b]) / tot[b].size())])
	quit()
