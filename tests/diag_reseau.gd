# Valeur des réglages de concession (règles 0.9b), mesure et non test. Le « joueur » est le joueur automatique du banc ;
# par-dessus, la politique étudiée règle ses concessions une fois par an. On compare la valeur fin 1960 à la même
# partie en règles 0.9b sans rien régler (« base »), et cette base à la même partie en règles 0.9.
#   remise_5      : 5 % de remise partout
#   remise_fiche  : dans chaque concession, le taux que la fiche annonce le plus rentable (marge prévue du trimestre)
#   vitrine_fiche : dans chaque concession, le hall que la prévision annonce le plus rentable
#   godot --headless --path . --script res://tests/diag_reseau.gd -- politiques=a,b graines=N strategies=a,b
extends SceneTree
const D = preload("res://moteur/D.gd")
const IA = preload("res://moteur/ia.gd")
const C = preload("res://moteur/commandes.gd")
const E = preload("res://moteur/moteur.gd")
const R = preload("res://moteur/reseau.gd")
const TOUTES := ["libre", "Populaire", "Innovant", "Généraliste", "Premium"]


func _combinaisons(n: int, k: int) -> Array:
	var out := []
	for masque in range(1 << n):
		var c := []
		for i in n:
			if (masque >> i) & 1:
				c.append(i)
		if c.size() == k:
			out.append(c)
	return out


func partie(strat: String, g: int, politique: String, regles := "0.9b") -> Array:
	var idx := TOUTES.find(strat)
	var w := IA.new_world(1000 + 37 * g + idx * 7, false, strat, false, 1960, true, regles, 1.0, 0.93)
	var j = w.companies[0]
	j.ai_mem["sans_remise"] = true            # le joueur du banc ne règle ses remises que si la politique le dit
	var taux := {}
	var mains := 0
	while w.t < w.end_t:
		if w.t >= 4 and w.t % 4 == 0 and politique != "aucune":
			R.regler(w, j)
			for k in E.dealer_keys(j):
				match politique:
					"remise_5":
						C.execute(w, j, {"cmd": "set_discount", "district": k, "rate": 0.05})
					"remise_fiche":
						var mieux: float = R.meilleure_remise(w, j, k)[0]
						C.execute(w, j, {"cmd": "set_discount", "district": k, "rate": mieux})
						taux[mieux] = taux.get(mieux, 0) + 1
					"vitrine_fiche":
						var actifs: Array = j.active_models()
						var places: int = int(j.halls[k]["places"])
						if actifs.size() <= places:
							continue
						var rangs := []
						for m in actifs:
							rangs.append(j.models.find(m))
						var choix := []
						var gain := 0.0
						for c in _combinaisons(actifs.size(), places):
							var noms := []
							for i in c:
								noms.append(actifs[i].base_name)
							var e := R.effet(w, j, k, {"vitrine": noms})
							if float(e["marge"]) > gain + 1.0:
								gain = float(e["marge"])
								choix = c.map(func(i): return rangs[i])
						if choix.is_empty():
							C.execute(w, j, {"cmd": "set_showroom", "district": k})
						else:
							C.execute(w, j, {"cmd": "set_showroom", "district": k, "models": choix})
							mains += 1
		C.advance(w)
		w.news.clear()
	var places := 0
	for k in j.halls:
		places += int(j.halls[k]["places"]) - R.places_base(j, k)
	var vr := 0.0
	for o in w.companies:
		if o != j and not o.bankrupt:
			vr += o.value()
	return [0.0 if j.bankrupt else j.value(), vr, taux, mains, places]


func _initialize() -> void:
	D.charger()
	var politiques := ["remise_5", "remise_fiche", "vitrine_fiche"]
	var sans09 := false
	var graines := 6
	var strategies := ["Populaire", "Innovant", "Généraliste"]
	for arg in OS.get_cmdline_user_args():
		var kv := arg.split("=")
		match kv[0]:
			"politiques": politiques = Array(kv[1].split(",")) if kv[1] != "" else []
			"visible": D.RESEAU["visible"] = float(kv[1])
			"sans09": sans09 = true
			"graines": graines = int(kv[1])
			"strategies": strategies = Array(kv[1].split(","))
	var base := {}
	var v9 := 0.0
	var r9 := 0.0
	var vb := 0.0
	var rb := 0.0
	var places := 0
	var detail := []
	for s in strategies:
		for g in graines:
			var b := partie(s, g, "aucune")
			var a: Array = b if sans09 else partie(s, g, "aucune", "0.9")
			base["%s|%d" % [s, g]] = b
			vb += b[0]; rb += b[1]; v9 += a[0]; r9 += a[1]; places += b[4]
			detail.append("%.1f→%.1f" % [a[0] / 1e6, b[0] / 1e6])
	var n := base.size()
	print("règles 0.9  : joueur %.2f M€, concurrents %.2f M€ (somme), en moyenne sur %d parties" % [v9 / n / 1e6, r9 / n / 1e6, n])
	print("règles 0.9b : joueur %.2f M€, concurrents %.2f M€ ; %.1f places ajoutées par le joueur automatique" % [vb / n / 1e6, rb / n / 1e6, float(places) / n])
	print("  partie par partie (0.9→0.9b) : ", ", ".join(detail))
	for pol in politiques:
		var ecart := 0.0
		var mieux := 0
		var pire := 0
		var taux := {}
		var mains := 0
		for s in strategies:
			for g in graines:
				var r := partie(s, g, pol)
				var b: Array = base["%s|%d" % [s, g]]
				ecart += r[0] - b[0]
				if r[0] > b[0] + 1000.0:
					mieux += 1
				elif r[0] < b[0] - 1000.0:
					pire += 1
				for x in r[2]:
					taux[x] = taux.get(x, 0) + r[2][x]
				mains += r[3]
		print("%-14s écart moyen %+6.0f k€ ; mieux %d, pire %d, égal %d%s%s" % [pol, ecart / n / 1000.0, mieux, pire, n - mieux - pire,
				(" ; taux choisis : %s" % str(taux)) if not taux.is_empty() else "", (" ; %.1f halls réglés à la main par partie" % (float(mains) / n)) if mains > 0 else ""])
	quit()
