# 0.15a7 : les buts des défis (jeu/defis.gd) sont-ils à portée ? Le joueur automatique joue chacun, dans plusieurs villes.
#   godot --headless --path . --script res://tests/diag_defis.gd -- <graines> <visages>
extends SceneTree
const IA = preload("res://moteur/ia.gd")
const E = preload("res://moteur/moteur.gd")
const C = preload("res://moteur/commandes.gd")
const D = preload("res://moteur/D.gd")
const T = preload("res://moteur/types.gd")
const Diag = preload("res://tests/diag_suiveurs.gd")


func _partie(g: int, vis: String, corps: String, part: float, fin: int, dehors: bool) -> Array:
	var w = IA.new_world(g, false, null, false, fin, true, "0.10", 1.0, 0.93, vis)
	w.chaine = true
	var bot := T.Company.new("Minerva", true)
	bot.cost_mult = 0.93
	bot.cash *= part
	bot.gamme = 5
	w.companies.insert(0, bot)
	if corps == "-":
		var best := [-INF, ""]
		for c in ["citadine", "berline", "break", "coupe", "utilitaire"]:
			var f = IA.best_design(w, bot, ["residentiel", "centre"], [c])
			if f != null and f[0] > best[0]:
				best = [f[0], c]
		corps = best[1]
	Diag._ouvrir(w, bot, corps)
	w.set_meta("joueur_auto", true)
	var citadines := 0
	var dehors_n := 0
	while w.t < w.end_t and not bot.bankrupt:
		if dehors:
			for p in ["belgique", "suisse", "allemagne"]:
				if bot.cash > 700000.0:
					C.execute(w, bot, {"cmd": "agence_ouvrir", "pays": p})
		C.advance(w)
		w.news.clear()
	for m in bot.models:
		if m.spec.body == "citadine":
			citadines += int(m.sold_total)
	for k in bot.export:
		dehors_n += int(bot.export[k]["vendues"])
	var rang := 1
	for c in w.companies:
		if c != bot and c.value() > bot.value():
			rang += 1
	return [corps, int(bot.value()), rang, citadines, dehors_n, bot.bankrupt]


func _init() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 2:                   # à quel point l'étranger enrichit-il ? la même partie avec et sans
		for g in a[0].split(","):
			for vis in a[1].split(","):
				var v: String = "" if vis == "-" else vis
				print(g, " ", vis, " ", a[2], "  sans ", _partie(int(g), v, "-", 1.0, int(a[2]), false), "  avec ", _partie(int(g), v, "-", 1.0, int(a[2]), true))
		print("FINI")
		quit()
		return
	for g in a[0].split(","):
		for vis in a[1].split(","):
			var v: String = "" if vis == "-" else vis
			print(g, " ", vis, "  1954 tête ", _partie(int(g), v, "-", 1.0, 1954, false), "  1955 citadine ", _partie(int(g), v, "citadine", 1.0, 1955, false),
					"  1957 étranger ", _partie(int(g), v, "-", 1.0, 1957, true), "  1956 poches ", _partie(int(g), v, "-", 0.75, 1956, false))
	print("FINI")
	quit()
