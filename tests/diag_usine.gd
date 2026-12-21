# Diagnostic 0.10a21 : taille des usines des concurrents en 1960, avec un joueur passif ou joué par l'IA,
# règles 0.10 (trois agrandissements au plus). Usage : --script res://tests/diag_usine.gd
extends SceneTree

const IA = preload("res://moteur/ia.gd")
const C = preload("res://moteur/commandes.gd")


func _initialize() -> void:
	for joueur_ia in [false, true]:
		for graine in [1, 2]:
			var w = IA.new_world(graine, joueur_ia, null, true, 1960, true, "0.10")
			if not joueur_ia:
				var j = load("res://moteur/types.gd").Company.new("Passif", false)
				w.companies.insert(0, j)
				C.execute(w, j, {"cmd": "found", "capacity": 200, "dealers": ["residentiel", "bourgeois"]})
			while w.t < w.end_t:
				C.advance(w)
			var lignes := []
			var total := 0.0
			for c in w.companies:
				total += float(c.last.get("sold", 0))
			for c in w.companies:
				lignes.append("%s cap %d ag %d part %d%% cash %dk" % [c.name, c.capacity, c.agrandissements,
						int(100.0 * float(c.last.get("sold", 0)) / maxf(1.0, total)), int(c.cash / 1000.0)])
			print("%s graine %d : %s" % ["IA" if joueur_ia else "passif", graine, " | ".join(lignes)])
	quit(0)
