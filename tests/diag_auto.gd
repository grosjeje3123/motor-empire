# Audit 0.10a22 : le joueur automatique (l'IA libre, coûts du mode Normal) face aux concurrents, règles 0.10.
#   godot --headless --path . --script res://tests/diag_auto.gd -- 1,2,3 [cout_joueur]
extends SceneTree
const IA = preload("res://moteur/ia.gd")
const C = preload("res://moteur/commandes.gd")


func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var cout := float(a[1]) if a.size() > 1 else 0.93
	for g in a[0].split(","):
		var w = IA.new_world(int(g), true, null, false, 1960, true, "0.10", 1.0, cout)
		var j = w.companies[0]
		var pr := []
		var caps := []
		while w.t < w.end_t:
			C.advance(w)
			w.news.clear()
			pr.append(int(j.profit_hist[-1]) if not j.profit_hist.is_empty() else 0)
			caps.append(j.capacity)
		var vals := []
		for c in w.companies:
			vals.append([c.name, 0 if c.bankrupt else int(c.value()), c.bankrupt, c.capacity, c.models.size(), c.dealers.size()])
		print("JSON ", JSON.stringify({"graine": int(g), "cout": cout, "profits": pr, "vals": vals}))
	quit()
