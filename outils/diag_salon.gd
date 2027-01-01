# 0.18a4 : qui gagne au Salon, et avec quoi, sur des parties entières.   -- <graine> <nombre>
extends SceneTree
const D = preload("res://moteur/D.gd")
const C = preload("res://moteur/commandes.gd")
const IA = preload("res://moteur/ia.gd")
const T = preload("res://moteur/types.gd")
const Diag = preload("res://tests/diag_suiveurs.gd")


func _init() -> void:
	var a := OS.get_cmdline_user_args()
	D.charger()
	var cartes: Array = D.VILLES.keys().filter(func(k): return k != "officielle")
	for g in range(int(a[0]), int(a[0]) + int(a[1])):
		var w = IA.new_world(g, false, null, false, 1975, true, "0.10", 1.0, 0.93, "", cartes[(g * 7) % cartes.size()])
		w.chaine = true
		var bot := T.Company.new("Minerva", true)
		bot.cost_mult = 0.93
		w.companies.insert(0, bot)
		Diag._ouvrir(w, bot, ["citadine", "berline", "break", "coupe", "utilitaire"][g % 5])
		w.set_meta("joueur_auto", true)
		while w.t < w.end_t:
			C.advance(w)
			w.news.clear()
			if int(w.salon.get("t", -1)) == w.t - 1:
				var s: Dictionary = w.salon
				var corps := {}
				for c in w.companies:
					for m in c.models:
						corps[c.name + m.name] = m.spec.body
				print("S ", g, " ", w.year() - 1, " public ", s["public"].get("qui", "-"), "/", corps.get(s["public"].get("qui", "") + s["public"].get("modele", ""), "-"), " %d%%" % int(100 * s["votes"][0]["part"]),
						" technique ", s["technique"].get("qui", "-"), " bides ", s["bide"].map(func(x): return x["qui"]))
	quit()
