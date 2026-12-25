# 0.14a4 : les concurrents suivent-ils le joueur sur un segment qui rapporte ? Le joueur automatique ouvre avec une
# carrosserie imposée (les deux meilleurs quartiers pour elle), puis joue seul jusqu'en 1960. Une ligne JSON par
# carrière : ce que chacun lance et quand, combien de trimestres le joueur reste seul sur sa première carrosserie,
# ses bénéfices, le classement final.
#   godot --headless --path . --script res://tests/diag_suiveurs.gd -- <graines> <carrosseries|-> [visages] [cout] [année de fin]
extends SceneTree
const IA = preload("res://moteur/ia.gd")
const E = preload("res://moteur/moteur.gd")
const C = preload("res://moteur/commandes.gd")
const D = preload("res://moteur/D.gd")
const T = preload("res://moteur/types.gd")


static func _ouvrir(w, c, corps: String) -> void:
	for _i in 2:
		var best = null
		for d in D.DISTRICTS:
			if c.dealers.has(d.key) or not IA._try_district(w, c, d.key):
				continue
			var found = IA.best_design(w, c, c.dealers + [d.key], [corps])
			c.lots.erase(d.key)
			var score: float = found[0] if found != null else 0.0
			if best == null or score > best[0]:
				best = [score, d.key]
		c.dealers.append(best[1])
		IA._try_district(w, c, best[1])
	var bd: Array = IA.best_design(w, c, null, [corps])
	var units: Dictionary = E.forecast(w, c, null, null, [[bd[1], bd[2]]])[0]
	IA._found_for(c, 1.15 * D.psum(units.values()))
	IA._starting_lots(w, c, bd[1], bd[2])
	E.order_model(w, c, IA.ai_name(c, bd[1]), bd[1], bd[2], true)
	c.spend = {}
	c.ai_mem["model_t"] = 0


func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var corps_liste: Array = Array(a[1].split(",")) if a.size() > 1 else ["-"]
	var visages: Array = Array(a[2].split(",")) if a.size() > 2 else [""]
	var cout := float(a[3]) if a.size() > 3 else 0.93
	var fin := int(a[4]) if a.size() > 4 else 1960
	for g in a[0].split(","):
		for vis in visages:
			if vis == "-":
				vis = ""
			for corps in corps_liste:
				var w
				if corps == "-":
					w = IA.new_world(int(g), true, null, false, fin, true, "0.10", 1.0, cout, vis)
				else:
					w = IA.new_world(int(g), false, null, false, fin, true, "0.10", 1.0, cout, vis)
					var bot := T.Company.new("Minerva", true)
					bot.cost_mult = cout
					w.companies.insert(0, bot)
					_ouvrir(w, bot, corps)
				var j = w.companies[0]
				w.set_meta("joueur_auto", true)
				var premier: String = j.models[0].spec.body
				var vus := {}
				var lances := []
				var seul := 0
				var profits := []
				var meneurs := []
				var marge_seul := 0.0
				while w.t < w.end_t:
					C.advance(w)
					w.news.clear()
					for c in w.companies:
						for m in c.models:
							if not vus.has(m):
								vus[m] = true
								lances.append([w.t, c.name, m.spec.body, m.spec.engine, m.spec.finish, int(m.price)])
					var rivaux := 0
					for c in w.companies:
						if c == j or c.bankrupt:
							continue
						for m in c.active_models():
							if m.spec.body == premier and not m.pending:
								rivaux += 1
					if rivaux == 0 and not j.bankrupt:
						seul += 1
					profits.append(int(j.profit_hist[-1]) if not j.profit_hist.is_empty() else 0)
					var meneur = null
					for c in w.companies:
						if not c.bankrupt and (meneur == null or c.value() > meneur.value()):
							meneur = c
					meneurs.append(meneur.name.left(1) if meneur != null else "?")
				var vals := []
				for c in w.companies:
					vals.append([c.name, 0 if c.bankrupt else int(c.value())])
				var tri := vals.duplicate()
				tri.sort_custom(func(x, y): return x[1] > y[1])
				var rang := 0
				for i in tri.size():
					if tri[i][0] == j.name:
						rang = i + 1
				var cum := 0
				for p in profits:
					cum += p
				print("JSON ", JSON.stringify({"graine": int(g), "visage": w.visage, "corps": premier, "quartiers": j.dealers,
						"seul": seul, "rang": rang, "faillite": j.bankrupt, "cumul": cum, "vals": vals, "lances": lances,
						"suivis": w.get_meta("suivis", []), "meneurs": "".join(meneurs), "industrie": w.companies.map(func(c): return [c.name, c.industrie]),
						"ventes": w.companies.map(func(c): return [c.name, c.units_hist.map(func(x): return int(x))]),
						"dividendes": w.companies.map(func(c): return [c.name, int(c.dividendes)]), "faillite_t": w.companies.map(func(c): return [c.name, c.faillite_t]),
						"profits": profits, "resultats": w.companies.map(func(c): return [c.name, c.profit_hist.map(func(x): return int(x))]), "faillites": w.companies.filter(func(c): return c.bankrupt).map(func(c): return c.name),
						"cap": w.companies.map(func(c): return [c.name, c.capacity, c.dealers.size(), c.active_models().size(), int(c.cash), int(c.debt)])}))
	quit()
