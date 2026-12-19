# Variété des offres et égalité des concurrents (règles 0.9d), mesure et non test : sur des parties automatiques,
# offres proposées au joueur par famille, familles différentes vues par partie, décisions permanentes prises par les
# concurrents, valeurs en fin de partie ; les mêmes parties en règles 0.9c pour comparer.
#   godot --headless --path . --script res://tests/diag_variete.gd -- graines=N strategies=a,b regles=0.9c,0.9d
extends SceneTree
const D = preload("res://moteur/D.gd")
const IA = preload("res://moteur/ia.gd")
const C = preload("res://moteur/commandes.gd")
const TOUTES := ["libre", "Populaire", "Innovant", "Généraliste", "Premium"]


func _initialize() -> void:
	D.charger()
	var graines := 6
	var strategies := ["Populaire", "Innovant", "Généraliste"]
	var regles := ["0.9c", "0.9d"]
	for arg in OS.get_cmdline_user_args():
		var kv := arg.split("=")
		match kv[0]:
			"graines": graines = int(kv[1])
			"strategies": strategies = Array(kv[1].split(","))
			"regles": regles = Array(kv[1].split(","))
			"ia": D.OFFRES["variete"]["ia"] = Array(kv[1].split(",")) if kv[1] != "" else []
			"salon": D.OFFRES["salon"]["stand"] = float(kv[1])
			"acier":                                             # chronique (0.9e) : acier=1.03,2 → +3 % pendant deux trimestres
				for h in D.CHRONIQUE:
					if h[4] == "acier":
						h[2]["steel"] = float(kv[1].split(",")[0])
						h[1] = h[0] + int(kv[1].split(",")[1]) - 1
			"sans": D.CHRONIQUE = D.CHRONIQUE.filter(func(h): return not Array(kv[1].split(",")).has(h[4]))     # chronique (0.9e) sans ces événements
	for rg in regles:
		var par_type := {}
		var familles := 0.0
		var total := 0.0
		var maxi_type := 0.0
		var vj := 0.0
		var vr := 0.0
		var decisions := {}
		var securite := 0
		var n := 0
		for s in strategies:
			for g in graines:
				var w := IA.new_world(1000 + 37 * g + TOUTES.find(s) * 7, false, s, false, 1960, true, rg, 1.0, 0.93)
				var j = w.companies[0]
				var vus := {}
				var dernier := 0
				while w.t < w.end_t:
					C.advance(w)
					w.news.clear()
					for o in w.offres:
						if o["company"] == j.name and int(o["id"]) > dernier:
							vus[o["type"]] = int(vus.get(o["type"], 0)) + 1
					dernier = w.offre_seq
				n += 1
				familles += vus.size()
				var plus := 0
				for t in vus:
					par_type[t] = int(par_type.get(t, 0)) + vus[t]
					total += vus[t]
					plus = maxi(plus, vus[t])
				maxi_type += plus
				vj += j.value() if not j.bankrupt else 0.0
				for c in w.companies:
					if c != j:
						vr += c.value() if not c.bankrupt else 0.0
						for k in c.ai_mem:
							if String(k).begins_with("decide_") or String(k) in ["offres_salon_oui", "offres_rallye_oui", "offres_salon_non", "offres_rallye_non"]:
								decisions[k] = int(decisions.get(k, 0)) + int(c.ai_mem[k])
						if c.securite:
							securite += 1
		var txt := []
		for t in par_type:
			txt.append("%s %.1f" % [t, float(par_type[t]) / n])
		print("règles %s, %d parties : %.1f offres au joueur par partie, %.1f familles différentes, la plus fréquente %.1f fois" % [rg, n, total / n, familles / n, maxi_type / n])
		print("   par famille : ", ", ".join(txt))
		print("   joueur %.2f M€, concurrents %.2f M€ ; concurrents : %s ; %d services de sécurité en fin de partie" % [vj / n / 1e6, vr / n / 1e6, str(decisions), securite])
	quit()
