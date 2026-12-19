# Valeur des ateliers (règles 0.9c), mesure et non test. Le « joueur » est le joueur automatique du banc, qui n'ouvre
# aucun atelier de lui-même ; par-dessus, la politique étudiée. On compare la valeur fin 1960 (ou `fin`) à la même
# partie en règles 0.9c sans atelier (« base »), et cette base à la même partie en règles 0.9b.
#   comme_ia     : la règle des concurrents (un atelier par an au plus, quand il se rembourse ; tarif le plus rentable)
#   partout_1952 : un atelier dans chaque concession dès 1952, tarif normal, et dans chaque concession ouverte ensuite
#   fiche        : un atelier par an au plus, là où la fiche annonce le meilleur gain à terme s'il est positif ; tarif
#                  de la fiche chaque année
#   godot --headless --path . --script res://tests/diag_atelier.gd -- politiques=a,b graines=N strategies=a,b fin=1960
extends SceneTree
const D = preload("res://moteur/D.gd")
const IA = preload("res://moteur/ia.gd")
const C = preload("res://moteur/commandes.gd")
const E = preload("res://moteur/moteur.gd")
const R = preload("res://moteur/reseau.gd")
const TOUTES := ["libre", "Populaire", "Innovant", "Généraliste", "Premium"]

var fin := 1960


func partie(strat: String, g: int, politique: String, regles := "0.9c") -> Array:
	var idx := TOUTES.find(strat)
	var w := IA.new_world(1000 + 37 * g + idx * 7, false, strat, false, fin, true, regles, 1.0, 0.93)
	var j = w.companies[0]
	j.ai_mem["sans_atelier"] = politique != "comme_ia"
	var av := 0.0
	while w.t < w.end_t:
		if regles == "0.9c" and w.t >= 8:
			R.regler(w, j)
			match politique:
				"partout_1952":
					for k in E.dealer_keys(j):
						if not j.halls[k]["atelier"]:
							C.execute(w, j, {"cmd": "open_garage", "district": k})
				"fiche":
					if w.t % 4 == 0:
						for k in E.dealer_keys(j):
							if j.halls[k]["atelier"]:
								C.execute(w, j, {"cmd": "set_garage_tariff", "district": k, "tariff": R.meilleur_tarif(w, j, k)})
						var mieux := ""
						var gain := 0.0
						for k in E.dealer_keys(j):
							if not j.halls[k]["atelier"]:
								var ch := R.chiffres_atelier(w, j, k)
								if float(ch["gain_terme"]) > gain:
									gain = float(ch["gain_terme"])
									mieux = k
						if mieux != "" and j.cash > R.cout_atelier(w) + 400000.0:
							C.execute(w, j, {"cmd": "open_garage", "district": mieux})
		C.advance(w)
		w.news.clear()
		av += j.last.get("av_recette", 0.0) - j.last.get("av_couts", 0.0)
	var n := 0
	for k in j.halls:
		if j.halls[k].get("atelier", false):
			n += 1
	var vr := 0.0
	for o in w.companies:
		if o != j and not o.bankrupt:
			vr += o.value()
	return [0.0 if j.bankrupt else j.value(), vr, n, av]


func _initialize() -> void:
	D.charger()
	var politiques := ["comme_ia", "partout_1952", "fiche"]
	var graines := 6
	var strategies := ["Populaire", "Innovant", "Généraliste"]
	for arg in OS.get_cmdline_user_args():
		var kv := arg.split("=")
		match kv[0]:
			"politiques": politiques = Array(kv[1].split(",")) if kv[1] != "" else []
			"graines": graines = int(kv[1])
			"strategies": strategies = Array(kv[1].split(","))
			"fin": fin = int(kv[1])
	var base := {}
	var v9 := 0.0
	var r9 := 0.0
	var vb := 0.0
	var rb := 0.0
	for s in strategies:
		for g in graines:
			var b := partie(s, g, "aucune")
			var a := partie(s, g, "aucune", "0.9b")
			base["%s|%d" % [s, g]] = b
			vb += b[0]; rb += b[1]; v9 += a[0]; r9 += a[1]
	var n := base.size()
	print("fin %d, %d parties" % [fin, n])
	print("règles 0.9b               : joueur %.2f M€, concurrents %.2f M€ (somme)" % [v9 / n / 1e6, r9 / n / 1e6])
	print("règles 0.9c, joueur sans atelier : joueur %.2f M€, concurrents %.2f M€" % [vb / n / 1e6, rb / n / 1e6])
	for pol in politiques:
		var ecart := 0.0
		var rival := 0.0
		var mieux := 0
		var pire := 0
		var ateliers := 0
		var av := 0.0
		for s in strategies:
			for g in graines:
				var r := partie(s, g, pol)
				var b: Array = base["%s|%d" % [s, g]]
				ecart += r[0] - b[0]
				rival += r[1] - b[1]
				if r[0] > b[0] + 1000.0:
					mieux += 1
				elif r[0] < b[0] - 1000.0:
					pire += 1
				ateliers += r[2]
				av += r[3]
		print("%-13s nous %+6.0f k€, concurrents %+6.0f k€ ; mieux %d, pire %d, égal %d ; %.1f ateliers, %.0f k€ de résultat d'atelier cumulé" % [pol,
				ecart / n / 1000.0, rival / n / 1000.0, mieux, pire, n - mieux - pire, float(ateliers) / n, av / n / 1000.0])
	quit()
