# 0.16a5 : une carrière automatique à la loupe : tous les deux ans, pour chaque constructeur, valeur, bénéfice annuel,
# ventes en ville et à l'étranger, places d'usine, modèles, concessions, caisse, direction.
#   godot --headless --path . --script res://tests/diag_detail.gd -- <graine> [année de fin]
extends SceneTree
const IA = preload("res://moteur/ia.gd")
const C = preload("res://moteur/commandes.gd")
const D = preload("res://moteur/D.gd")
const T = preload("res://moteur/types.gd")
const E = preload("res://moteur/moteur.gd")
const Diag = preload("res://tests/diag_suiveurs.gd")
const CORPS := ["citadine", "berline", "break", "coupe", "utilitaire"]


func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var g := int(a[0])
	var fin := int(a[1]) if a.size() > 1 else 1975
	D.charger()
	var villes := [""]
	for v in D.REGLES_010["visages"]["liste"]:
		if v["cle"] != "":
			villes.append(v["cle"])
	var w = IA.new_world(g, false, null, false, fin, true, "0.10", 1.0, 0.93, villes[g % villes.size()])
	w.chaine = true
	var bot := T.Company.new("Minerva", true)
	bot.cost_mult = 0.93
	w.companies.insert(0, bot)
	Diag._ouvrir(w, bot, CORPS[g % 5])
	w.set_meta("joueur_auto", true)
	print(g, " ", w.visage, " ", CORPS[g % 5])
	while w.t < w.end_t:
		C.advance(w)
		for n in w.news:
			if "lauriers" in n or "direction" in n or "faillite" in n or "actionnaires" in n:
				print("      ", w.date(), " ", n)
		w.news.clear()
		if w.t % 8 == 0:
			print(w.year() - 1)
			for c in w.companies:
				if c.bankrupt:
					continue
				var an := int(D.psum_last(c.profit_hist, 4) / 1000)
				print("   %-10s valeur %6d  béné %6d  ville %4d  export %4d  places %4d (%2d %%)  caisse %6d  conc %d  %-7s %s" % [c.name, int(c.value() / 1000), an,
						int(c.last.get("units", 0)) - 0, int(c.last.get("export_units", 0)), c.capacity, int(100 * c.last.get("util", 0.0)), int(c.cash / 1000), E.dealer_keys(c).size(),
						c.ai_mem.get("forme", ""), " ".join(c.active_models().map(func(m): return "%s/%s/%d:%d" % [m.spec.body.left(4), m.spec.engine, int(m.price / 100), int(m.last.get("sold", 0))]))])
	quit()
