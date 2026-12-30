# 0.17a1 : ce que disent et changent les événements de 1961 à 1975 dans une carrière automatique (Minerva comprise) :
# les annonces, les décisions des constructeurs, les conséquences chiffrées de la une, et ce que vaut la télévision.
#   godot --headless --path . --script res://tests/diag_suite.gd -- <graine>
extends SceneTree
const IA = preload("res://moteur/ia.gd")
const C = preload("res://moteur/commandes.gd")
const D = preload("res://moteur/D.gd")
const T = preload("res://moteur/types.gd")
const E = preload("res://moteur/moteur.gd")
const Cf = preload("res://moteur/carrefours.gd")
const Diag = preload("res://tests/diag_suiveurs.gd")
const CORPS := ["citadine", "berline", "break", "coupe", "utilitaire"]


func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var g := int(a[0])
	D.charger()
	var Ev = load("res://jeu/evenements.gd")
	var villes := [""]
	for v in D.REGLES_010["visages"]["liste"]:
		if v["cle"] != "":
			villes.append(v["cle"])
	var w = IA.new_world(g, false, null, false, 1975, true, "0.10", 1.0, 0.93, villes[g % villes.size()])
	w.chaine = true
	var bot := T.Company.new("Minerva", true)
	bot.cost_mult = 0.93
	w.companies.insert(0, bot)
	Diag._ouvrir(w, bot, CORPS[g % 5])
	w.set_meta("joueur_auto", true)
	print(g, " ", w.visage, " ", CORPS[g % 5], " suite ", w.suite_active())
	var noms := []
	for x in Cf.liste():
		for o in x["options"]:
			noms.append(String(o["nouvelle"]))
	while w.t < w.end_t:
		C.advance(w)
		for n in w.news:
			if D.CHRONIQUE_SUITE.any(func(h): return h[3] == n and n != "") or D.HISTORY.any(func(h): return h[3] == n) or noms.any(func(o): return n.ends_with(o)) or "télévision" in n:
				print("  ", w.date(), "  ", n)
		w.news.clear()
		for e in Ev.tous(w):
			if e["t"] == w.t and w.t >= 44 and not bot.bankrupt:
				var cq: Dictionary = Ev.consequences(w, bot, e)
				for k in ["pays", "vous", "eux"]:
					for l in cq[k]:
						print("        [%s] %s : %s" % [k, l[0], l[1]])
		if w.t in [75, 80, 90, 100]:
			for c in w.active():
				var avant: Array = E.forecast(w, c)
				var s: Array = c.campagnes.duplicate()
				c.campagnes.append({"type": "television", "cible": "", "reste": 1})
				var apres: Array = E.forecast(w, c)
				c.campagnes = s
				print("     télé %s %-10s ventes %d + %d, marge +%d" % [w.date(), c.name, int(D.psum(avant[0].values())), int(D.psum(apres[0].values()) - D.psum(avant[0].values())), int(apres[1] - avant[1])])
	quit()
