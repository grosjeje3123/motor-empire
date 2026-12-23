# Audit 0.10a22 : le joueur automatique (l'IA libre, coûts du mode Normal) face aux concurrents, règles 0.10.
#   godot --headless --path . --script res://tests/diag_auto.gd -- 1,2,3 [cout_joueur] [montclair|-] [visage|hasard]
extends SceneTree
const IA = preload("res://moteur/ia.gd")
const C = preload("res://moteur/commandes.gd")
const D = preload("res://moteur/D.gd")
const Carriere = preload("res://jeu/carriere.gd")


func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var cout := float(a[1]) if a.size() > 1 else 0.93
	var style: String = a[2] if a.size() > 2 else ""
	var visage: String = a[3] if a.size() > 3 else ""
	for g in a[0].split(","):
		var w = IA.new_world(int(g), true, null, false, 1960, true, "0.10", 1.0, cout, visage)
		var j = w.companies[0]
		w.set_meta("joueur_auto", true)    # les concurrents le traitent comme un joueur (moteur/caracteres.gd)
		if style == "montclair":           # un joueur qui grandit comme Montclair, avec les coûts du joueur
			j.bias = D.MONTCLAIR_BIAS.duplicate()
			j.ai_mem.merge(D.MONTCLAIR_STYLE, true)
		var pr := []
		var caps := []
		var coups := {"Montclair": [], "Adler": [], "Bellandi": []}  # 0.11a3 : les coups de caractère, par trimestre
		while w.t < w.end_t:
			C.advance(w)
			for n in w.news:
				var txt := str(n)
				if "Montclair baisse de" in txt:
					coups["Montclair"].append(w.t)
				elif "recrute un ingénieur réputé" in txt:
					coups["Adler"].append(w.t)
				elif "en face de la vôtre" in txt:
					coups["Bellandi"].append(w.t)
			w.news.clear()
			pr.append(int(j.profit_hist[-1]) if not j.profit_hist.is_empty() else 0)
			caps.append(j.capacity)
		var vals := []
		for c in w.companies:
			vals.append([c.name, 0 if c.bankrupt else int(c.value()), c.bankrupt, c.capacity, c.models.size(), c.dealers.size()])
		var titres := {}                   # audit 0.11a5 : qui tient chaque titre du palmarès, et où en est le joueur
		for pal in Carriere.PALMARES:
			var rangs := []
			for c in w.companies:
				if not c.bankrupt and c.capacity + c.models.size() > 0:
					rangs.append([c.name, Carriere.note_palmares(c, pal[0])])
			rangs.sort_custom(func(x, y): return x[1] > y[1])
			titres[pal[0]] = rangs
		print("JSON ", JSON.stringify({"graine": int(g), "cout": cout, "profits": pr, "vals": vals, "coups": coups, "style": style, "visage": w.visage, "clienteles": w.clienteles, "titres": titres}))
	quit()
